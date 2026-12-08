enum EnergySourceMode {
  gridOnly,
  solarOnly,
  solarAndBattery,
  criticalLoadsOnly,
}

class EnergyManagementResult {
  final EnergySourceMode mode;
  final double solarUsed;
  final double batteryUsed;
  final double gridUsed;
  final double remainingDemand;
  final bool prioritizeCriticalAppliances;
  final String message;

  const EnergyManagementResult({
    required this.mode,
    required this.solarUsed,
    required this.batteryUsed,
    required this.gridUsed,
    required this.remainingDemand,
    required this.prioritizeCriticalAppliances,
    required this.message,
  });
}
