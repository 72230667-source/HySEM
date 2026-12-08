import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'appliance_store.dart';
import 'scenario.dart';
import 'appliance.dart';

class ScenarioStore extends ChangeNotifier {
  ScenarioStore._() {
    ApplianceStore.instance.addListener(_syncAppliances);
  }

  static final ScenarioStore instance = ScenarioStore._();

  final SupabaseClient _supabase = Supabase.instance.client;
  final Uuid _uuid = const Uuid();

  final List<EnergyScenario> _scenarios = [];

  String? _activeScenarioId;
  String? _loadedUserId;

  bool _isInitialized = false;
  bool _isLoading = false;

  List<EnergyScenario> get scenarios => List.unmodifiable(_scenarios);

  String? get activeScenarioId => _activeScenarioId;

  bool get isInitialized => _isInitialized;
  bool get isLoading => _isLoading;

  int get scenarioCount => _scenarios.length;

  bool get hasActiveScenario => activeScenario != null;

  EnergyScenario? get activeScenario {
    if (_activeScenarioId == null) return null;

    for (final scenario in _scenarios) {
      if (scenario.id == _activeScenarioId) return scenario;
    }

    return null;
  }

  // LOAD USER SCENARIOS FROM SUPABASE
  Future<void> initialize() async {
    final userId = _supabase.auth.currentUser?.id;

    if (userId == null) {
      _scenarios.clear();
      _activeScenarioId = null;
      _loadedUserId = null;
      _isInitialized = false;
      notifyListeners();
      return;
    }

    if (_isLoading) return;

    if (_isInitialized && _loadedUserId == userId) return;

    _isLoading = true;
    notifyListeners();

    try {
      final response = await _supabase
          .from('scenarios')
          .select()
          .eq('user_id', userId)
          .order('created_at');

      final loadedScenarios = <EnergyScenario>[];
      String? activeId;

      for (final item in response) {
        final row = Map<String, dynamic>.from(item);
        final scenarioData = Map<String, dynamic>.from(
          row['scenario_data'] as Map,
        );

        scenarioData['id'] = row['id'];
        scenarioData['name'] = row['name'];
        scenarioData['description'] = row['description'];

        final scenario = EnergyScenario.fromJson(scenarioData);
        loadedScenarios.add(scenario);

        if (row['is_active'] == true) {
          activeId = scenario.id;
        }
      }

      _scenarios
        ..clear()
        ..addAll(loadedScenarios);

      _activeScenarioId = activeId;
      _loadedUserId = userId;
      _isInitialized = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // CREATE
  Future<bool> addScenario(EnergyScenario scenario) async {
    final duplicateName = _scenarios.any(
      (item) =>
          item.name.trim().toLowerCase() == scenario.name.trim().toLowerCase(),
    );

    if (duplicateName) return false;

    final savedScenario = _copyWithId(scenario, _uuid.v4());

    final response = await _supabase
        .from('scenarios')
        .insert({
          'id': savedScenario.id,
          'name': savedScenario.name,
          'description': savedScenario.description,
          'scenario_data': savedScenario.toJson(),
          'is_active': false,
        })
        .select()
        .single();

    final inserted = _scenarioFromRow(response);

    _scenarios.add(inserted);
    notifyListeners();

    return true;
  }

  // UPDATE
  Future<bool> updateScenario(EnergyScenario updatedScenario) async {
    final index = _scenarios.indexWhere(
      (item) => item.id == updatedScenario.id,
    );

    if (index == -1) return false;

    final duplicateName = _scenarios.any(
      (item) =>
          item.id != updatedScenario.id &&
          item.name.trim().toLowerCase() ==
              updatedScenario.name.trim().toLowerCase(),
    );

    if (duplicateName) return false;

    final response = await _supabase
        .from('scenarios')
        .update({
          'name': updatedScenario.name,
          'description': updatedScenario.description,
          'scenario_data': updatedScenario.toJson(),
        })
        .eq('id', updatedScenario.id)
        .select()
        .maybeSingle();

    if (response == null) return false;

    _scenarios[index] = _scenarioFromRow(response);
    notifyListeners();

    return true;
  }

  // ACTIVATE
  Future<bool> activateScenario(String id) async {
    final exists = _scenarios.any((item) => item.id == id);
    if (!exists) return false;

    // First deactivate the user's other scenarios.
    await _supabase
        .from('scenarios')
        .update({'is_active': false})
        .eq('is_active', true);

    // Then activate the selected scenario.
    final response = await _supabase
        .from('scenarios')
        .update({'is_active': true})
        .eq('id', id)
        .select('id')
        .maybeSingle();

    if (response == null) return false;

    _activeScenarioId = id;
    notifyListeners();

    return true;
  }

  // DEACTIVATE
  Future<void> deactivateScenario() async {
    if (_activeScenarioId == null) return;

    final id = _activeScenarioId!;

    await _supabase.from('scenarios').update({'is_active': false}).eq('id', id);

    _activeScenarioId = null;
    notifyListeners();
  }

  // DELETE
  Future<bool> deleteScenario(String id) async {
    final index = _scenarios.indexWhere((item) => item.id == id);
    if (index == -1) return false;

    final deletedRows = await _supabase
        .from('scenarios')
        .delete()
        .eq('id', id)
        .select('id');

    if (deletedRows.isEmpty) return false;

    _scenarios.removeAt(index);

    if (_activeScenarioId == id) {
      _activeScenarioId = null;
    }

    notifyListeners();
    return true;
  }

  // FIND
  EnergyScenario? getScenarioById(String id) {
    for (final scenario in _scenarios) {
      if (scenario.id == id) return scenario;
    }

    return null;
  }

  // CREATE A COPY WITH A NEW ID
  EnergyScenario _copyWithId(EnergyScenario scenario, String id) {
    return EnergyScenario(
      id: id,
      name: scenario.name,
      description: scenario.description,
      appliancePriorities: scenario.appliancePriorities,
      gridAvailableRules: scenario.gridAvailableRules,
      gridUnavailableRules: scenario.gridUnavailableRules,
      batteryReservePercent: scenario.batteryReservePercent,
      useWeatherForecast: scenario.useWeatherForecast,
    );
  }

  // CONVERT A DATABASE ROW INTO A SCENARIO
  EnergyScenario _scenarioFromRow(Map<String, dynamic> row) {
    final data = Map<String, dynamic>.from(row['scenario_data'] as Map);

    data['id'] = row['id'];
    data['name'] = row['name'];
    data['description'] = row['description'];

    return EnergyScenario.fromJson(data);
  }

  // KEEP APPLIANCE ASSIGNMENTS SYNCHRONIZED
  void _syncAppliances() async {
    final applianceStore = ApplianceStore.instance;

    // Wait until the appliance list has finished loading.
    if (!applianceStore.isInitialized) return;

    final currentIds = applianceStore.appliances
        .map((appliance) => appliance.id)
        .toSet();

    for (var i = 0; i < _scenarios.length; i++) {
      final scenario = _scenarios[i];

      final updatedAssignments = Map<String, AppliancePriority>.from(
        scenario.appliancePriorities,
      );

      final previousLength = updatedAssignments.length;

      updatedAssignments.removeWhere(
        (id, priority) => !currentIds.contains(id),
      );

      if (updatedAssignments.length == previousLength) continue;

      final updatedScenario = scenario.copyWith(
        appliancePriorities: updatedAssignments,
      );

      try {
        await _supabase
            .from('scenarios')
            .update({'scenario_data': updatedScenario.toJson()})
            .eq('id', scenario.id);

        _scenarios[i] = updatedScenario;
        notifyListeners();
      } catch (error) {
        debugPrint('Could not synchronize scenario appliances: $error');
      }
    }
  }

  void disposeStore() {
    ApplianceStore.instance.removeListener(_syncAppliances);
  }
}
