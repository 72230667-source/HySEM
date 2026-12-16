import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:hysem/models/energy_system_config.dart';
import 'package:hysem/models/energy_readings.dart';
import 'package:hysem/models/energy_management_result.dart';
import 'package:hysem/services/energy_management_service.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();

    SharedPreferences.setMockInitialValues({});

    await Supabase.initialize(
      url: 'https://example.supabase.co',
      publishableKey: 'test-anon-key',
    );
  });

  const config = EnergySystemConfig(
    batteryType: 'Test Battery',
    batteryCapacityAh: 100,
    batteryMinVoltage: 10.5,
    batteryMaxVoltage: 14.4,
    batteryRatedVoltage: 12,
    hasSolar: true,
    hasPublicGrid: true,
  );

  Future<EnergyManagementResult> evaluate({
    required double batteryVoltage,
    required double solarPower,
    required double householdConsumption,
    required bool gridAvailable,
  }) {
    return EnergyManagementService.evaluateAndNotify(
      config: config,
      readings: EnergyReadings(
        id: 'test-reading-3',
        batteryVoltage: batteryVoltage,
        solarPower: solarPower,
        householdConsumption: householdConsumption,
        gridPower: 0,
        gridAvailable: gridAvailable,
        recordedAt: DateTime(2026, 12, 4),
      ),
      batteryReservePercentage: 20,
    );
  }

  group('Energy Management Service Tests', () {
    test('Uses public grid when it is available', () async {
      final result = await evaluate(
        batteryVoltage: 13.2,
        solarPower: 1000,
        householdConsumption: 800,
        gridAvailable: true,
      );

      expect(result.mode, EnergySourceMode.gridOnly);
      expect(result.gridUsed, 800);
      expect(result.solarUsed, 0);
      expect(result.batteryUsed, 0);
    });

    test('Uses solar when solar covers consumption', () async {
      final result = await evaluate(
        batteryVoltage: 13.2,
        solarPower: 1200,
        householdConsumption: 800,
        gridAvailable: false,
      );

      expect(result.mode, EnergySourceMode.solarOnly);
      expect(result.solarUsed, 800);
      expect(result.batteryUsed, 0);
      expect(result.remainingDemand, 0);
    });

    test('Uses battery when solar is insufficient', () async {
      final result = await evaluate(
        batteryVoltage: 13.2,
        solarPower: 300,
        householdConsumption: 800,
        gridAvailable: false,
      );

      expect(result.mode, EnergySourceMode.solarAndBattery);
      expect(result.solarUsed, 300);
      expect(result.batteryUsed, 500);
      expect(result.remainingDemand, 0);
    });

    test(
      'Prioritizes critical appliances when battery reaches reserve',
      () async {
        final result = await evaluate(
          batteryVoltage: 11.0,
          solarPower: 300,
          householdConsumption: 800,
          gridAvailable: false,
        );

        expect(result.mode, EnergySourceMode.criticalLoadsOnly);
        expect(result.prioritizeCriticalAppliances, true);
        expect(result.batteryUsed, 0);
        expect(result.remainingDemand, 500);
      },
    );
  });
}
