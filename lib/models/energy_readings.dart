class EnergyReadings {
  final String id;
  final double batteryVoltage;
  final double solarPower;
  final double householdConsumption;
  final double gridPower;
  final bool gridAvailable;
  final DateTime recordedAt;

  const EnergyReadings({
    required this.id,
    required this.batteryVoltage,
    required this.solarPower,
    required this.householdConsumption,
    required this.gridPower,
    required this.gridAvailable,
    required this.recordedAt,
  });
}
