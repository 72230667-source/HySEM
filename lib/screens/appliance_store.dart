import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'appliance.dart';
import '../models/energy_management_result.dart';
import '../services/appliance_controller.dart';

class ApplianceStore extends ChangeNotifier {
  ApplianceStore._();

  static final ApplianceStore instance = ApplianceStore._();

  final SupabaseClient _supabase = Supabase.instance.client;
  final Uuid _uuid = const Uuid();

  final List<Appliance> _appliances = [];

  bool _isInitialized = false;
  bool _isLoading = false;

  // Read-only appliance list.
  List<Appliance> get appliances => List.unmodifiable(_appliances);

  bool get isInitialized => _isInitialized;
  bool get isLoading => _isLoading;

  int get totalCount => _appliances.length;

  int get runningCount =>
      _appliances.where((a) => a.status == ApplianceStatus.on).length;

  int get totalConsumption => _appliances
      .where((a) => a.status == ApplianceStatus.on)
      .fold(0, (total, a) => total + a.power);

  // Convert database values into an Appliance object.
  Appliance _fromMap(Map<String, dynamic> data) {
    return Appliance(
      id: data['id'].toString(),
      name: data['name'] as String,
      power: (data['power'] as num).toInt(),
      priority: AppliancePriority.values.byName(data['priority'] as String),
      status: ApplianceStatus.values.byName(data['status'] as String),
      mode: ApplianceMode.values.byName(data['mode'] as String),
      preferredSource: EnergySource.values.byName(
        data['preferred_source'] as String,
      ),
      highPowerSetting: HighPowerSetting.values.byName(
        data['high_power_setting'] as String,
      ),
    );
  }

  // Convert an Appliance object into database values.
  Map<String, dynamic> _toMap(Appliance appliance) {
    return {
      'id': appliance.id,
      'name': appliance.name,
      'power': appliance.power,
      'priority': appliance.priority.name,
      'status': appliance.status.name,
      'mode': appliance.mode.name,
      'preferred_source': appliance.preferredSource.name,
      'high_power_setting': appliance.highPowerSetting.name,
    };
  }

  // Load the logged-in user's appliances from Supabase.
  Future<void> initialize() async {
    if (_isInitialized || _isLoading) return;

    _isLoading = true;
    notifyListeners();

    try {
      final response = await _supabase
          .from('appliances')
          .select()
          .order('created_at');

      _appliances
        ..clear()
        ..addAll(
          (response as List).map(
            (item) => _fromMap(item as Map<String, dynamic>),
          ),
        );

      _isInitialized = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Find an appliance by ID.
  Appliance? getApplianceById(String id) {
    for (final appliance in _appliances) {
      if (appliance.id == id) return appliance;
    }
    return null;
  }

  // Add an appliance.
  Future<bool> addAppliance(Appliance appliance) async {
    final idIsUuid = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-8][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
    ).hasMatch(appliance.id);

    final savedAppliance = Appliance(
      id: idIsUuid ? appliance.id : _uuid.v4(),
      name: appliance.name,
      power: appliance.power,
      priority: appliance.priority,
      status: appliance.status,
      mode: appliance.mode,
      preferredSource: appliance.preferredSource,
      highPowerSetting: appliance.highPowerSetting,
    );

    final alreadyExists = _appliances.any((a) => a.id == savedAppliance.id);

    if (alreadyExists) return false;

    final response = await _supabase
        .from('appliances')
        .insert(_toMap(savedAppliance))
        .select()
        .single();

    final insertedAppliance = _fromMap(response);

    _appliances.add(insertedAppliance);
    notifyListeners();

    return true;
  }

  // Update an existing appliance.
  Future<bool> updateAppliance(Appliance updatedAppliance) async {
    final index = _appliances.indexWhere((a) => a.id == updatedAppliance.id);

    if (index == -1) return false;

    final response = await _supabase
        .from('appliances')
        .update(_toMap(updatedAppliance))
        .eq('id', updatedAppliance.id)
        .select()
        .maybeSingle();

    if (response == null) return false;

    _appliances[index] = _fromMap(response);
    notifyListeners();

    return true;
  }

  // Delete an appliance.
  Future<bool> deleteAppliance(String id) async {
    final index = _appliances.indexWhere((a) => a.id == id);

    if (index == -1) return false;

    final deletedRows = await _supabase
        .from('appliances')
        .delete()
        .eq('id', id)
        .select('id');

    if (deletedRows.isEmpty) return false;

    _appliances.removeAt(index);
    notifyListeners();

    return true;
  }

  // Toggle an appliance ON/OFF manually.
  Future<bool> toggleAppliance(String id) async {
    final index = _appliances.indexWhere((a) => a.id == id);

    if (index == -1) return false;

    final appliance = _appliances[index];

    final newStatus = appliance.status == ApplianceStatus.on
        ? ApplianceStatus.off
        : ApplianceStatus.on;

    final response = await _supabase
        .from('appliances')
        .update({'status': newStatus.name})
        .eq('id', id)
        .select()
        .maybeSingle();

    if (response == null) return false;

    _appliances[index] = _fromMap(response);
    notifyListeners();

    return true;
  }

  // Evaluate which running appliances should remain on or be turned off.
  // This method only returns recommendations. It does not change statuses.
  ApplianceControlDecision evaluateAppliances(
    EnergyManagementResult energyResult,
  ) {
    return ApplianceController.evaluate(
      appliances: appliances,
      energyResult: energyResult,
    );
  }
}
