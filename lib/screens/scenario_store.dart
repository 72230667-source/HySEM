import 'package:flutter/foundation.dart';

import 'appliance_store.dart';
import 'scenario.dart';
import 'appliance.dart';

class ScenarioStore extends ChangeNotifier {
  ScenarioStore._() {
    ApplianceStore.instance.addListener(_syncAppliances);
  }

  static final ScenarioStore instance = ScenarioStore._();

  final List<EnergyScenario> _scenarios = [];

  String? _activeScenarioId;

  List<EnergyScenario> get scenarios => List.unmodifiable(_scenarios);

  String? get activeScenarioId => _activeScenarioId;

  EnergyScenario? get activeScenario {
    if (_activeScenarioId == null) return null;

    for (final scenario in _scenarios) {
      if (scenario.id == _activeScenarioId) {
        return scenario;
      }
    }

    return null;
  }

  int get scenarioCount => _scenarios.length;

  bool get hasActiveScenario => activeScenario != null;

  // CREATE
  bool addScenario(EnergyScenario scenario) {
    final duplicateId = _scenarios.any((item) => item.id == scenario.id);

    final duplicateName = _scenarios.any(
      (item) =>
          item.name.trim().toLowerCase() == scenario.name.trim().toLowerCase(),
    );

    if (duplicateId || duplicateName) return false;

    _scenarios.add(scenario);

    // Do not activate automatically.
    // The user chooses when to activate a scenario.
    notifyListeners();
    return true;
  }

  // UPDATE
  bool updateScenario(EnergyScenario updatedScenario) {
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

    _scenarios[index] = updatedScenario;

    notifyListeners();
    return true;
  }

  // ACTIVATE
  bool activateScenario(String id) {
    final exists = _scenarios.any((item) => item.id == id);

    if (!exists) return false;

    _activeScenarioId = id;

    notifyListeners();
    return true;
  }

  // DEACTIVATE
  void deactivateScenario() {
    _activeScenarioId = null;
    notifyListeners();
  }

  // DELETE
  bool deleteScenario(String id) {
    final index = _scenarios.indexWhere((item) => item.id == id);

    if (index == -1) return false;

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

  // Keep scenario appliance assignments synchronized
  // with the Appliances page.
  void _syncAppliances() {
    final currentIds = ApplianceStore.instance.appliances
        .map((appliance) => appliance.id)
        .toSet();

    bool changed = false;

    for (var i = 0; i < _scenarios.length; i++) {
      final scenario = _scenarios[i];

      final updatedAssignments = Map<String, AppliancePriority>.from(
        scenario.appliancePriorities,
      );

      final previousLength = updatedAssignments.length;

      updatedAssignments.removeWhere(
        (id, priority) => !currentIds.contains(id),
      );

      if (updatedAssignments.length != previousLength) {
        _scenarios[i] = scenario.copyWith(
          appliancePriorities: updatedAssignments,
        );

        changed = true;
      }
    }

    if (changed) {
      notifyListeners();
    }
  }

  void disposeStore() {
    ApplianceStore.instance.removeListener(_syncAppliances);
  }
}
