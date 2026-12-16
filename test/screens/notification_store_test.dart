import 'package:flutter_test/flutter_test.dart';

import 'package:hysem/models/energy_management_result.dart';
import 'package:hysem/models/energy_readings.dart';
import 'package:hysem/models/energy_system_config.dart';
import 'package:hysem/services/energy_manager.dart';
import 'package:hysem/services/energy_calculator.dart';

void main() {
  const config = EnergySystemConfig(
    batteryMinVoltage: 11.0,
    batteryMaxVoltage: 13.0,
    batteryRatedVoltage: 12.0,
    hasSolar: true,
    hasPublicGrid: true,
  );

  EnergyReadings createReadings({
    required bool gridAvailable,
    required double batteryVoltage,
  }) {
    return EnergyReadings(
      id: 'test-reading-1',
      batteryVoltage: batteryVoltage,
      solarPower: 300,
      householdConsumption: 800,
      gridPower: gridAvailable ? 800 : 0,
      gridAvailable: gridAvailable,
      recordedAt: DateTime.now(),
    );
  }

  EnergyManagementResult evaluate({
    required bool gridAvailable,
    required double batteryVoltage,
  }) {
    return EnergyManager.evaluate(
      config: config,
      readings: createReadings(
        gridAvailable: gridAvailable,
        batteryVoltage: batteryVoltage,
      ),
      batteryReservePercentage: 20,
    );
  }

  group('Energy management tests', () {
    test('Grid availability gives priority to public grid', () {
      final result = evaluate(gridAvailable: true, batteryVoltage: 12.8);

      expect(result.mode, EnergySourceMode.gridOnly);
      expect(result.prioritizeCriticalAppliances, false);
    });

    test('Solar and battery operate when grid is unavailable', () {
      final result = evaluate(gridAvailable: false, batteryVoltage: 12.8);

      expect(result.mode, EnergySourceMode.solarAndBattery);
      expect(result.prioritizeCriticalAppliances, false);
    });

    test('Battery reserve triggers critical appliance priority', () {
      final result = evaluate(gridAvailable: false, batteryVoltage: 11.2);

      expect(result.mode, EnergySourceMode.criticalLoadsOnly);
      expect(result.prioritizeCriticalAppliances, true);
    });

    test('Battery percentage is calculated correctly', () {
      final percentage = EnergyCalculator.calculateBatteryPercentage(
        currentVoltage: 12.0,
        config: config,
      );

      expect(percentage, 50.0);
    });

    test('Battery percentage stays within 0 to 100', () {
      final percentage = EnergyCalculator.calculateBatteryPercentage(
        currentVoltage: 14.0,
        config: config,
      );

      expect(percentage, 100.0);
    });
  });
}
