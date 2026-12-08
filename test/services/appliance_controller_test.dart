import 'package:flutter_test/flutter_test.dart';

import 'package:hysem/models/energy_management_result.dart';
import 'package:hysem/screens/appliance.dart';
import 'package:hysem/services/appliance_controller.dart';

void main() {
  final critical = Appliance(
    id: '1',
    name: 'Refrigerator',
    power: 200,
    priority: AppliancePriority.critical,
    status: ApplianceStatus.on,
    mode: ApplianceMode.automatic,
    preferredSource: EnergySource.any,
  );

  final medium = Appliance(
    id: '2',
    name: 'Television',
    power: 120,
    priority: AppliancePriority.medium,
    status: ApplianceStatus.on,
    mode: ApplianceMode.manual,
    preferredSource: EnergySource.any,
  );

  final low = Appliance(
    id: '3',
    name: 'Washing Machine',
    power: 800,
    priority: AppliancePriority.low,
    status: ApplianceStatus.on,
    mode: ApplianceMode.recommendation,
    preferredSource: EnergySource.any,
  );

  test('Keeps running appliances on when energy is sufficient', () {
    const energyResult = EnergyManagementResult(
      mode: EnergySourceMode.solarOnly,
      solarUsed: 1000,
      batteryUsed: 0,
      gridUsed: 0,
      remainingDemand: 0,
      prioritizeCriticalAppliances: false,
      message: 'Solar covers consumption.',
    );

    final result = ApplianceController.evaluate(
      appliances: [critical, medium, low],
      energyResult: energyResult,
    );

    expect(result.appliancesToKeepOn.length, 3);
    expect(result.appliancesToTurnOff, isEmpty);
  });

  test('Keeps critical appliances and identifies others to turn off', () {
    const energyResult = EnergyManagementResult(
      mode: EnergySourceMode.criticalLoadsOnly,
      solarUsed: 300,
      batteryUsed: 0,
      gridUsed: 0,
      remainingDemand: 700,
      prioritizeCriticalAppliances: true,
      message: 'Battery reserve reached.',
    );

    final result = ApplianceController.evaluate(
      appliances: [critical, medium, low],
      energyResult: energyResult,
    );

    expect(result.appliancesToKeepOn.length, 1);
    expect(result.appliancesToKeepOn.first.name, 'Refrigerator');

    expect(result.appliancesToTurnOff.length, 2);
    expect(
      result.appliancesToTurnOff.map((a) => a.name).toList(),
      containsAll(['Television', 'Washing Machine']),
    );
  });

  test('Ignores appliances that are already off', () {
    const energyResult = EnergyManagementResult(
      mode: EnergySourceMode.criticalLoadsOnly,
      solarUsed: 300,
      batteryUsed: 0,
      gridUsed: 0,
      remainingDemand: 700,
      prioritizeCriticalAppliances: true,
      message: 'Battery reserve reached.',
    );

    final offAppliance = Appliance(
      id: '4',
      name: 'Air Conditioner',
      power: 1500,
      priority: AppliancePriority.low,
      status: ApplianceStatus.off,
      mode: ApplianceMode.automatic,
      preferredSource: EnergySource.any,
    );

    final result = ApplianceController.evaluate(
      appliances: [critical, offAppliance],
      energyResult: energyResult,
    );

    expect(result.appliancesToKeepOn.length, 1);
    expect(result.appliancesToTurnOff, isEmpty);
  });
}
