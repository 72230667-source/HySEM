import '../models/energy_management_result.dart';
import '../screens/appliance.dart';

class ApplianceControlDecision {
  final List<Appliance> appliancesToKeepOn;
  final List<Appliance> appliancesToTurnOff;

  const ApplianceControlDecision({
    required this.appliancesToKeepOn,
    required this.appliancesToTurnOff,
  });
}

class ApplianceController {
  static ApplianceControlDecision evaluate({
    required List<Appliance> appliances,
    required EnergyManagementResult energyResult,
  }) {
    final currentlyRunning = appliances
        .where((appliance) => appliance.status == ApplianceStatus.on)
        .toList();

    // If energy is sufficient, keep currently running appliances on.
    if (!energyResult.prioritizeCriticalAppliances) {
      return ApplianceControlDecision(
        appliancesToKeepOn: currentlyRunning,
        appliancesToTurnOff: [],
      );
    }

    // When energy is limited, keep only running critical appliances.
    final criticalAppliances = currentlyRunning
        .where((appliance) => appliance.priority == AppliancePriority.critical)
        .toList();

    final otherAppliances = currentlyRunning
        .where((appliance) => appliance.priority != AppliancePriority.critical)
        .toList();

    return ApplianceControlDecision(
      appliancesToKeepOn: criticalAppliances,
      appliancesToTurnOff: otherAppliances,
    );
  }
}
