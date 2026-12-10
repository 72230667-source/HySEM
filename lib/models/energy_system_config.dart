class EnergySystemConfig {
  final String? batteryType;
  final double? batteryCapacityAh;

  final double? batteryMinVoltage;
  final double? batteryMaxVoltage;

  final double batteryRatedVoltage;

  // Maximum verified power limits. Null means not yet configured.
  final double? maxGridCapacityW;
  final double? maxBatteryDischargePowerW;

  final bool hasSolar;
  final bool hasPublicGrid;

  const EnergySystemConfig({
    this.batteryType,
    this.batteryCapacityAh,
    this.batteryMinVoltage,
    this.batteryMaxVoltage,
    this.batteryRatedVoltage = 12.0,
    this.maxGridCapacityW,
    this.maxBatteryDischargePowerW,
    this.hasSolar = true,
    this.hasPublicGrid = true,
  });
}
