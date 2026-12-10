import '../models/appliance_recommendation.dart';
import '../models/energy_readings.dart';
import '../models/energy_system_config.dart';
import '../screens/appliance.dart';
import '../screens/scenario.dart';
import 'energy_calculator.dart';

class ApplianceRecommendationEngine {
  static const Duration defaultMaxReadingAge = Duration(minutes: 2);

  static List<ApplianceRecommendation> evaluate({
    required List<Appliance> appliances,
    required EnergyReadings readings,
    required EnergySystemConfig config,
    required double batteryReservePercentage,
    EnergyScenario? activeScenario,
    DateTime? now,
    Duration maxReadingAge = defaultMaxReadingAge,
  }) {
    if (batteryReservePercentage < 0 ||
        batteryReservePercentage > 100 ||
        readings.solarPower < 0 ||
        readings.householdConsumption < 0 ||
        readings.gridPower < 0 ||
        maxReadingAge <= Duration.zero) {
      throw ArgumentError('Invalid energy configuration or readings.');
    }

    final currentTime = now ?? DateTime.now();

    // Sort OFF appliances by scenario priority, then lower power first.
    final sortedAppliances =
        appliances.where((a) => a.status == ApplianceStatus.off).toList()
          ..sort((a, b) {
            final priorityA =
                activeScenario?.appliancePriorities[a.id] ?? a.priority;
            final priorityB =
                activeScenario?.appliancePriorities[b.id] ?? b.priority;

            final priorityComparison = priorityA.index.compareTo(
              priorityB.index,
            );

            if (priorityComparison != 0) {
              return priorityComparison;
            }

            final powerComparison = a.power.compareTo(b.power);

            if (powerComparison != 0) {
              return powerComparison;
            }

            return a.id.compareTo(b.id);
          });

    // Track the remaining capacity of each energy source.
    final budget = _AvailablePower(
      grid: config.maxGridCapacityW != null && config.maxGridCapacityW! > 0
          ? (config.maxGridCapacityW! - readings.gridPower)
                .clamp(0.0, double.infinity)
                .toDouble()
          : null,
      solar: config.hasSolar
          ? (readings.solarPower - readings.householdConsumption)
                .clamp(0.0, double.infinity)
                .toDouble()
          : 0.0,
      battery:
          config.maxBatteryDischargePowerW != null &&
              config.maxBatteryDischargePowerW! > 0
          ? (config.maxBatteryDischargePowerW! -
                    (readings.householdConsumption - readings.solarPower).clamp(
                      0.0,
                      double.infinity,
                    ))
                .clamp(0.0, double.infinity)
                .toDouble()
          : null,
    );

    final recommendations = <ApplianceRecommendation>[];

    for (final appliance in sortedAppliances) {
      final priority =
          activeScenario?.appliancePriorities[appliance.id] ??
          appliance.priority;

      final action = activeScenario == null
          ? _defaultAction(priority, readings.gridAvailable)
          : (readings.gridAvailable
                    ? activeScenario.gridAvailableRules[priority]
                    : activeScenario.gridUnavailableRules[priority]) ??
                ScenarioApplianceAction.operate;

      if (action == ScenarioApplianceAction.delay) {
        recommendations.add(
          _recommendation(
            appliance,
            RecommendationStatus.wait,
            'Wait before turning on',
            'Do not turn on ${appliance.name} yet. Your active scenario recommends delaying this appliance.',
            'Scenario rule: delay.',
          ),
        );
        continue;
      }

      if (action == ScenarioApplianceAction.keepOff) {
        recommendations.add(
          _recommendation(
            appliance,
            RecommendationStatus.keepOff,
            'Keep appliance OFF',
            '${appliance.name} should remain OFF according to your active scenario.',
            'Scenario rule: keep off.',
          ),
        );
        continue;
      }

      if (!_isReadingFresh(readings.recordedAt, currentTime, maxReadingAge)) {
        recommendations.add(
          _insufficient(
            appliance,
            'HySEM cannot recommend turning on ${appliance.name} because the latest energy readings are outdated or have an invalid timestamp. Wait for updated readings.',
            'Energy readings are not fresh.',
          ),
        );
        continue;
      }

      if (appliance.power <= 0) {
        recommendations.add(
          _insufficient(
            appliance,
            'The power consumption of ${appliance.name} must be greater than zero.',
            'Invalid appliance power.',
          ),
        );
        continue;
      }

      final reserve =
          activeScenario?.batteryReservePercent.toDouble() ??
          batteryReservePercentage;

      ApplianceRecommendation result;

      // When the public grid is available, use only the grid.
      if (readings.gridAvailable && config.hasPublicGrid) {
        result = _allocateGrid(appliance, budget);
      } else {
        result = _allocateAlternativeSource(
          appliance: appliance,
          readings: readings,
          config: config,
          reserve: reserve,
          budget: budget,
        );
      }

      recommendations.add(result);
    }

    return recommendations;
  }

  static bool _isReadingFresh(
    DateTime recordedAt,
    DateTime now,
    Duration maxReadingAge,
  ) {
    final age = now.difference(recordedAt);
    return !age.isNegative && age <= maxReadingAge;
  }

  static ScenarioApplianceAction _defaultAction(
    AppliancePriority priority,
    bool gridAvailable,
  ) {
    if (gridAvailable) return ScenarioApplianceAction.operate;

    switch (priority) {
      case AppliancePriority.critical:
        return ScenarioApplianceAction.operate;
      case AppliancePriority.medium:
        return ScenarioApplianceAction.delay;
      case AppliancePriority.low:
        return ScenarioApplianceAction.keepOff;
    }
  }

  // Allocate grid capacity cumulatively.
  static ApplianceRecommendation _allocateGrid(
    Appliance appliance,
    _AvailablePower budget,
  ) {
    final remaining = budget.grid;

    if (remaining == null) {
      return _insufficient(
        appliance,
        'The maximum grid capacity has not been configured, so HySEM cannot verify spare grid power.',
        'Unknown maximum grid capacity.',
      );
    }

    if (remaining >= appliance.power) {
      budget.grid = remaining - appliance.power;

      return _canTurnOn(
        appliance,
        'The grid has ${remaining.toStringAsFixed(0)} W of available capacity before this appliance is added.',
      );
    }

    return _recommendation(
      appliance,
      RecommendationStatus.wait,
      'Wait before turning on ${appliance.name}',
      '${appliance.name} cannot be turned ON yet. Remaining grid capacity: ${remaining.toStringAsFixed(0)} W.',
      'Insufficient remaining grid capacity.',
    );
  }

  // When the grid is unavailable, use solar first, then battery.
  static ApplianceRecommendation _allocateAlternativeSource({
    required Appliance appliance,
    required EnergyReadings readings,
    required EnergySystemConfig config,
    required double reserve,
    required _AvailablePower budget,
  }) {
    switch (appliance.preferredSource) {
      case EnergySource.grid:
        return _wait(
          appliance,
          'The public grid is unavailable.',
          'Grid power is unavailable.',
        );

      case EnergySource.solar:
        return _allocateSolar(appliance, budget);

      case EnergySource.battery:
        return _allocateBattery(
          appliance: appliance,
          readings: readings,
          config: config,
          reserve: reserve,
          budget: budget,
        );

      case EnergySource.any:
        // Try solar first.
        if (budget.solar >= appliance.power) {
          return _allocateSolar(appliance, budget);
        }

        // If solar is insufficient, try battery.
        return _allocateBattery(
          appliance: appliance,
          readings: readings,
          config: config,
          reserve: reserve,
          budget: budget,
        );
    }
  }

  static ApplianceRecommendation _allocateSolar(
    Appliance appliance,
    _AvailablePower budget,
  ) {
    if (budget.solar >= appliance.power) {
      budget.solar -= appliance.power;

      return _canTurnOn(appliance, 'Sufficient solar surplus is available.');
    }

    return _wait(
      appliance,
      'There is not enough remaining solar surplus to power ${appliance.name}.',
      'Insufficient solar surplus.',
    );
  }

  static ApplianceRecommendation _allocateBattery({
    required Appliance appliance,
    required EnergyReadings readings,
    required EnergySystemConfig config,
    required double reserve,
    required _AvailablePower budget,
  }) {
    final batteryPercentage = EnergyCalculator.calculateBatteryPercentage(
      currentVoltage: readings.batteryVoltage,
      config: config,
    );

    if (batteryPercentage == null) {
      return _insufficient(
        appliance,
        'Battery voltage limits are not configured. HySEM cannot verify the remaining battery percentage.',
        'Unknown battery percentage.',
      );
    }

    if (batteryPercentage <= reserve) {
      return _recommendation(
        appliance,
        RecommendationStatus.keepOff,
        'Protect battery reserve',
        '${appliance.name} should remain OFF to protect the battery reserve.',
        'Battery level is at or below the configured reserve.',
      );
    }

    final remaining = budget.battery;

    if (remaining == null) {
      return _insufficient(
        appliance,
        'Maximum battery discharge power has not been configured. HySEM cannot verify that the battery can safely supply this appliance.',
        'Unknown maximum battery discharge power.',
      );
    }

    if (remaining >= appliance.power) {
      budget.battery = remaining - appliance.power;

      return _canTurnOn(
        appliance,
        'The battery is above its reserve and has ${remaining.toStringAsFixed(0)} W of available discharge capacity before this appliance is added.',
      );
    }

    return _wait(
      appliance,
      'The battery does not have enough remaining discharge power for ${appliance.name}.',
      'Insufficient battery discharge capacity.',
    );
  }

  static ApplianceRecommendation _canTurnOn(
    Appliance appliance,
    String reason,
  ) {
    return _recommendation(
      appliance,
      RecommendationStatus.canTurnOn,
      'You can turn ON ${appliance.name}',
      '${appliance.name} can be turned ON now. $reason',
      reason,
    );
  }

  static ApplianceRecommendation _wait(
    Appliance appliance,
    String message,
    String reason,
  ) {
    return _recommendation(
      appliance,
      RecommendationStatus.wait,
      'Wait before turning on',
      message,
      reason,
    );
  }

  static ApplianceRecommendation _insufficient(
    Appliance appliance,
    String message,
    String reason,
  ) {
    return _recommendation(
      appliance,
      RecommendationStatus.insufficientInformation,
      'Power availability unknown',
      message,
      reason,
    );
  }

  static ApplianceRecommendation _recommendation(
    Appliance appliance,
    RecommendationStatus status,
    String title,
    String message,
    String reason,
  ) {
    return ApplianceRecommendation(
      applianceId: appliance.id,
      applianceName: appliance.name,
      status: status,
      title: title,
      message: message,
      reason: reason,
    );
  }
}

// Tracks the remaining power available from each source.
class _AvailablePower {
  double? grid;
  double solar;
  double? battery;

  _AvailablePower({
    required this.grid,
    required this.solar,
    required this.battery,
  });
}
