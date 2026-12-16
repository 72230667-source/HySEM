import 'package:shared_preferences/shared_preferences.dart';

import '../models/energy_system_config.dart';
import '../models/energy_readings.dart';
import '../models/energy_management_result.dart';
import '../screens/appliance_store.dart';
import '../screens/notification_store.dart';
import '../screens/scenario_store.dart';

import 'energy_manager.dart';
import 'energy_readings_service.dart';
import 'appliance_recommendation_engine.dart';

class EnergyManagementService {
  static final EnergyReadingsService _readingsService = EnergyReadingsService();

  static const String _batteryReserveKey = 'battery_reserve';
  static const double _defaultBatteryReserve = 20.0;

  // Maximum allowed age of energy readings.
  static const Duration maxReadingAge = Duration(minutes: 2);

  // Read the user's saved battery reserve.
  static Future<double> getBatteryReservePercentage() async {
    final preferences = await SharedPreferences.getInstance();

    return preferences.getDouble(_batteryReserveKey) ?? _defaultBatteryReserve;
  }

  // Check whether energy readings are recent and valid.
  static bool _areReadingsFresh(EnergyReadings readings) {
    final age = DateTime.now().difference(readings.recordedAt);

    return !age.isNegative && age <= maxReadingAge;
  }

  // Evaluate energy readings and generate notifications.
  static Future<EnergyManagementResult> evaluateAndNotify({
    required EnergySystemConfig config,
    required EnergyReadings readings,
    double? batteryReservePercentage,
  }) async {
    final scenario = ScenarioStore.instance.activeScenario;

    final savedReserve =
        batteryReservePercentage ?? await getBatteryReservePercentage();

    // The active scenario reserve takes priority.
    final reserve = scenario?.batteryReservePercent.toDouble() ?? savedReserve;

    // Evaluate the overall energy system.
    final energyResult = EnergyManager.evaluate(
      config: config,
      readings: readings,
      batteryReservePercentage: reserve,
    );

    // Do not generate notifications from outdated readings.
    if (!_areReadingsFresh(readings)) {
      return energyResult;
    }

    // Preserve the existing appliance evaluation.
    final applianceDecision = ApplianceStore.instance.evaluateAppliances(
      energyResult,
    );

    // Generate smart recommendations for OFF appliances.
    final recommendations = ApplianceRecommendationEngine.evaluate(
      appliances: ApplianceStore.instance.appliances,
      readings: readings,
      config: config,
      batteryReservePercentage: reserve,
      activeScenario: scenario,
    );

    // Generate existing energy notifications.
    await NotificationStore.instance.evaluateEnergyNotifications(
      energyResult: energyResult,
      applianceDecision: applianceDecision,
      readings: readings,
      config: config,
      batteryReservePercentage: reserve,
      readingId: readings.id,
    );

    // Generate appliance recommendations.
    await NotificationStore.instance.evaluateApplianceRecommendations(
      recommendations,
      readingId: readings.id,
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
