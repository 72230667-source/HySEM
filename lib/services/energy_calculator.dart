import '../models/energy_system_config.dart';

class EnergyCalculator {
  // Returns null until actual battery voltage limits are configured.
  static double? calculateBatteryPercentage({
    required double currentVoltage,
    required EnergySystemConfig config,
  }) {
    final minVoltage = config.batteryMinVoltage;
    final maxVoltage = config.batteryMaxVoltage;

    if (minVoltage == null || maxVoltage == null) {
      return null;
    }

    if (maxVoltage <= minVoltage) {
      throw ArgumentError(
        'Maximum battery voltage must be greater than minimum voltage.',
      );
    }

    final percentage =
        ((currentVoltage - minVoltage) / (maxVoltage - minVoltage)) * 100;

    return percentage.clamp(0.0, 100.0);
  }

  static double calculateSolarBalance({
    required double solarPower,
    required double householdConsumption,
  }) {
    return solarPower - householdConsumption;
  }

  static double calculateRemainingDemand({
    required double solarPower,
    required double householdConsumption,
  }) {
    return (householdConsumption - solarPower).clamp(0.0, double.infinity);
  }

  static double calculateSolarSurplus({
    required double solarPower,
    required double householdConsumption,
  }) {
    return (solarPower - householdConsumption).clamp(0.0, double.infinity);
  }
}
