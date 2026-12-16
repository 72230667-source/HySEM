import 'package:flutter_test/flutter_test.dart';

import 'package:hysem/models/appliance_recommendation.dart';
import 'package:hysem/models/energy_readings.dart';
import 'package:hysem/models/energy_system_config.dart';
import 'package:hysem/screens/appliance.dart';
import 'package:hysem/screens/scenario.dart';
import 'package:hysem/services/appliance_recommendation_engine.dart';

void main() {
  const config = EnergySystemConfig(
    batteryMinVoltage: 11,
    batteryMaxVoltage: 14,
    batteryRatedVoltage: 12,
    maxGridCapacityW: 3000,
    maxBatteryDischargePowerW: 2000,
  );

  const appliance = Appliance(
    id: '1',
    name: 'Washing Machine',
    power: 500,
    priority: AppliancePriority.critical,
    status: ApplianceStatus.off,
    mode: ApplianceMode.recommendation,
    preferredSource: EnergySource.solar,
  );

  EnergyReadings readings({
    double solar = 1500,
    double consumption = 1000,
    double batteryVoltage = 13,
    double gridPower = 1000,
    bool gridAvailable = false,
    DateTime? recordedAt,
  }) {
    return EnergyReadings(
      id: 'test-reading-2',
      batteryVoltage: batteryVoltage,
      solarPower: solar,
      householdConsumption: consumption,
      gridPower: gridPower,
      gridAvailable: gridAvailable,
      recordedAt: recordedAt ?? DateTime.now(),
    );
  }

  test('Recommends turning on when solar surplus is sufficient', () {
    final result = ApplianceRecommendationEngine.evaluate(
      appliances: [appliance],
      readings: readings(),
      config: config,
      batteryReservePercentage: 20,
    );

    expect(result.length, 1);
    expect(result.first.status, RecommendationStatus.canTurnOn);
  });

  test('Recommends waiting when solar surplus is insufficient', () {
    final result = ApplianceRecommendationEngine.evaluate(
      appliances: [appliance],
      readings: readings(solar: 1200, consumption: 1000),
      config: config,
      batteryReservePercentage: 20,
    );

    expect(result.first.status, RecommendationStatus.wait);
  });

  test('Protects battery when its reserve is reached', () {
    final batteryAppliance = appliance.copyWith(
      preferredSource: EnergySource.battery,
    );

    final result = ApplianceRecommendationEngine.evaluate(
      appliances: [batteryAppliance],
      readings: readings(solar: 0, consumption: 500, batteryVoltage: 11),
      config: config,
      batteryReservePercentage: 20,
    );

    expect(result.first.status, RecommendationStatus.keepOff);
  });

  test('Does not approve grid power when capacity is unknown', () {
    const unknownGridConfig = EnergySystemConfig();

    final gridAppliance = appliance.copyWith(
      preferredSource: EnergySource.grid,
    );

    final result = ApplianceRecommendationEngine.evaluate(
      appliances: [gridAppliance],
      readings: readings(gridAvailable: true, gridPower: 1000),
      config: unknownGridConfig,
      batteryReservePercentage: 20,
    );

    expect(result.first.status, RecommendationStatus.insufficientInformation);
  });

  test('Follows the active scenario delay rule', () {
    final scenario =
        EnergyScenario.create(
          id: 'scenario1',
          name: 'Energy Saving',
          description: 'Save energy',
        ).copyWith(
          gridUnavailableRules: {
            AppliancePriority.critical: ScenarioApplianceAction.operate,
            AppliancePriority.medium: ScenarioApplianceAction.delay,
            AppliancePriority.low: ScenarioApplianceAction.keepOff,
          },
        );

    final mediumAppliance = appliance.copyWith(
      priority: AppliancePriority.medium,
    );

    final result = ApplianceRecommendationEngine.evaluate(
      appliances: [mediumAppliance],
      readings: readings(),
      config: config,
      batteryReservePercentage: 20,
      activeScenario: scenario,
    );

    expect(result.first.status, RecommendationStatus.wait);
  });

  test('Does not recommend appliances already running', () {
    final runningAppliance = appliance.copyWith(status: ApplianceStatus.on);

    final result = ApplianceRecommendationEngine.evaluate(
      appliances: [runningAppliance],
      readings: readings(),
      config: config,
      batteryReservePercentage: 20,
    );

    expect(result, isEmpty);
  });

  test('Does not approve appliances using readings older than two minutes', () {
    final now = DateTime.now();

    final result = ApplianceRecommendationEngine.evaluate(
      appliances: [appliance],
      readings: readings(recordedAt: now.subtract(const Duration(minutes: 3))),
      config: config,
      batteryReservePercentage: 20,
      now: now,
    );

    expect(result.first.status, RecommendationStatus.insufficientInformation);
    expect(result.first.reason, 'Energy readings are not fresh.');
  });

  test('Does not approve appliances using future-dated readings', () {
    final now = DateTime.now();

    final result = ApplianceRecommendationEngine.evaluate(
      appliances: [appliance],
      readings: readings(recordedAt: now.add(const Duration(minutes: 1))),
      config: config,
      batteryReservePercentage: 20,
      now: now,
    );

    expect(result.first.status, RecommendationStatus.insufficientInformation);
  });
}
