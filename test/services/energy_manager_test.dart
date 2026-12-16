import 'package:flutter_test/flutter_test.dart';

import 'package:hysem/models/energy_system_config.dart';
import 'package:hysem/models/energy_readings.dart';
import 'package:hysem/models/energy_management_result.dart';
import 'package:hysem/services/energy_manager.dart';

void main() {
  const config = EnergySystemConfig(
    batteryType: 'Test Battery',
    batteryCapacityAh: 100,
    batteryMinVoltage: 11,
    batteryMaxVoltage: 14,
    batteryRatedVoltage: 12,
    hasSolar: true,
    hasPublicGrid: true,
  );

  test('Grid supplies the household when available', () {
    final readings = EnergyReadings(
      id: 'test-reading-4',
      batteryVoltage: 12,
      solarPower: 1000,
      householdConsumption: 1500,
      gridPower: 1500,
      gridAvailable: true,
      recordedAt: DateTime(2026, 12, 4),
    );

    final result = EnergyManager.evaluate(
      config: config,
      readings: readings,
      batteryReservePercentage: 20,
    );

    expect(result.mode, EnergySourceMode.gridOnly);
    expect(result.gridUsed, 1500);
    expect(result.batteryUsed, 0);
  });

  test('Solar supplies the household when grid is unavailable', () {
    final readings = EnergyReadings(
      id: 'test-reading-5',
      batteryVoltage: 12,
      solarPower: 1500,
      householdConsumption: 1000,
      gridPower: 0,
      gridAvailable: false,
      recordedAt: DateTime(2026, 12, 4),
    );

    final result = EnergyManager.evaluate(
      config: config,
      readings: readings,
      batteryReservePercentage: 20,
    );

    expect(result.mode, EnergySourceMode.solarOnly);
    expect(result.solarUsed, 1000);
    expect(result.batteryUsed, 0);
  });

  test('Battery helps when grid is unavailable and solar is insufficient', () {
    final readings = EnergyReadings(
      id: 'test-reading-6',
      batteryVoltage: 13,
      solarPower: 500,
      householdConsumption: 1000,
      gridPower: 0,
      gridAvailable: false,
      recordedAt: DateTime(2026, 12, 4),
    );

    final result = EnergyManager.evaluate(
      config: config,
      readings: readings,
      batteryReservePercentage: 20,
    );

    expect(result.mode, EnergySourceMode.solarAndBattery);
    expect(result.solarUsed, 500);
    expect(result.batteryUsed, 500);
  });

  test('Critical appliances are prioritized at battery reserve', () {
    final readings = EnergyReadings(
      id: 'test-reading-7',
      batteryVoltage: 11,
      solarPower: 300,
      householdConsumption: 1000,
      gridPower: 0,
      gridAvailable: false,
      recordedAt: DateTime(2026, 12, 4),
    );

    final result = EnergyManager.evaluate(
      config: config,
      readings: readings,
      batteryReservePercentage: 20,
    );

    expect(result.mode, EnergySourceMode.criticalLoadsOnly);
    expect(result.prioritizeCriticalAppliances, true);
    expect(result.batteryUsed, 0);
  });
}
