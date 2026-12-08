import '../models/energy_system_config.dart';
import '../models/energy_readings.dart';
import '../models/energy_management_result.dart';
import 'energy_calculator.dart';

class EnergyManager {
  static EnergyManagementResult evaluate({
    required EnergySystemConfig config,
    required EnergyReadings readings,
    required double batteryReservePercentage,
  }) {
    if (readings.solarPower < 0 ||
        readings.householdConsumption < 0 ||
        batteryReservePercentage < 0 ||
        batteryReservePercentage > 100) {
      throw ArgumentError('Invalid energy readings or battery reserve.');
    }

    final householdConsumption = readings.householdConsumption;

    // 1. Public grid has priority whenever available.
    final gridAvailable = config.hasPublicGrid && readings.gridAvailable;

    if (gridAvailable) {
      return EnergyManagementResult(
        mode: EnergySourceMode.gridOnly,
        solarUsed: 0,
        batteryUsed: 0,
        gridUsed: householdConsumption,
        remainingDemand: 0,
        prioritizeCriticalAppliances: false,
        message: 'Public grid is supplying the household.',
      );
    }

    // 2. If grid is unavailable, use solar first.
    final solarProduction = config.hasSolar ? readings.solarPower : 0.0;

    final solarUsed = solarProduction
        .clamp(0.0, householdConsumption)
        .toDouble();

    final remainingDemand = householdConsumption - solarUsed;

    // Solar covers the entire household demand.
    if (remainingDemand <= 0) {
      return EnergyManagementResult(
        mode: EnergySourceMode.solarOnly,
        solarUsed: solarUsed,
        batteryUsed: 0,
        gridUsed: 0,
        remainingDemand: 0,
        prioritizeCriticalAppliances: false,
        message: 'Solar energy covers household consumption.',
      );
    }

    // 3. Calculate battery percentage only when limits are configured.
    final batteryPercentage = EnergyCalculator.calculateBatteryPercentage(
      currentVoltage: readings.batteryVoltage,
      config: config,
    );

    // 4. Unknown battery limits: do not assume battery use is safe.
    if (batteryPercentage == null) {
      return EnergyManagementResult(
        mode: EnergySourceMode.criticalLoadsOnly,
        solarUsed: solarUsed,
        batteryUsed: 0,
        gridUsed: 0,
        remainingDemand: remainingDemand,
        prioritizeCriticalAppliances: true,
        message:
            'Battery specifications are not configured. Battery use is disabled and only critical appliances should be prioritized.',
      );
    }

    // 5. Use battery only if it is above the reserve.
    if (batteryPercentage > batteryReservePercentage) {
      return EnergyManagementResult(
        mode: EnergySourceMode.solarAndBattery,
        solarUsed: solarUsed,
        batteryUsed: remainingDemand,
        gridUsed: 0,
        remainingDemand: 0,
        prioritizeCriticalAppliances: false,
        message:
            'Grid unavailable. Solar and battery are supplying the household.',
      );
    }

    // 6. Battery has reached its reserve.
    return EnergyManagementResult(
      mode: EnergySourceMode.criticalLoadsOnly,
      solarUsed: solarUsed,
      batteryUsed: 0,
      gridUsed: 0,
      remainingDemand: remainingDemand,
      prioritizeCriticalAppliances: true,
      message:
          'Grid unavailable and battery reserve reached. Only critical appliances should remain active.',
    );
  }
}
