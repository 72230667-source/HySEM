class EnergySystemConfig {
  final String? batteryType;
  final double? batteryCapacityAh;

  final double? batteryMinVoltage;
  final double? batteryMaxVoltage;

  // Confirmed nominal battery voltage.
  final double batteryRatedVoltage;

  final bool hasSolar;
  final bool hasPublicGrid;

  const EnergySystemConfig({
    this.batteryType,
    this.batteryCapacityAh,
    this.batteryMinVoltage,
    this.batteryMaxVoltage,
    this.batteryRatedVoltage = 12.0,
    this.hasSolar = true,
    this.hasPublicGrid = true,
  });
}
