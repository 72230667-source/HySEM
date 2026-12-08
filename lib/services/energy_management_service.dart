import 'package:shared_preferences/shared_preferences.dart';

import '../models/energy_system_config.dart';
import '../models/energy_readings.dart';
import '../models/energy_management_result.dart';
import '../screens/appliance_store.dart';
import '../screens/notification_store.dart';

import 'energy_manager.dart';
import 'energy_readings_service.dart';

class EnergyManagementService {
  static final EnergyReadingsService _readingsService = EnergyReadingsService();

  static const String _batteryReserveKey = 'battery_reserve';
  static const double _defaultBatteryReserve = 20.0;

  // Read the user's saved battery reserve.
  static Future<double> getBatteryReservePercentage() async {
    final preferences = await SharedPreferences.getInstance();

    return preferences.getDouble(_batteryReserveKey) ?? _defaultBatteryReserve;
  }

  // Evaluate readings and generate relevant notifications.
  static Future<EnergyManagementResult> evaluateAndNotify({
    required EnergySystemConfig config,
    required EnergyReadings readings,
    double? batteryReservePercentage,
  }) async {
    final reserve =
        batteryReservePercentage ?? await getBatteryReservePercentage();

    final energyResult = EnergyManager.evaluate(
      config: config,
      readings: readings,
      batteryReservePercentage: reserve,
    );

    final applianceDecision = ApplianceStore.instance.evaluateAppliances(
      energyResult,
    );

    await NotificationStore.instance.evaluateEnergyNotifications(
      energyResult: energyResult,
      applianceDecision: applianceDecision,
      readings: readings,
      config: config,
    );

    return energyResult;
  }

  // Retrieve the latest readings from Supabase and evaluate them.
  static Future<EnergyManagementResult?> evaluateLatestReadings({
    required EnergySystemConfig config,
    double? batteryReservePercentage,
  }) async {
    final readings = await _readingsService.getLatestReadings();

    if (readings == null) {
      return null;
    }

    return evaluateAndNotify(
      config: config,
      readings: readings,
      batteryReservePercentage: batteryReservePercentage,
    );
  }
}
