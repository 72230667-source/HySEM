import 'package:flutter/foundation.dart';

import 'appliance.dart';

class ApplianceStore extends ChangeNotifier {
  ApplianceStore._();

  static final ApplianceStore instance = ApplianceStore._();

  final List<Appliance> _appliances = [];

  // Read-only appliance list
  List<Appliance> get appliances => List.unmodifiable(_appliances);

  int get totalCount => _appliances.length;

  int get runningCount =>
      _appliances.where((a) => a.status == ApplianceStatus.on).length;

  int get totalConsumption => _appliances
      .where((a) => a.status == ApplianceStatus.on)
      .fold(0, (total, a) => total + a.power);

  // Find an appliance by ID
  Appliance? getApplianceById(String id) {
    for (final appliance in _appliances) {
      if (appliance.id == id) return appliance;
    }
    return null;
  }

  // Add
  bool addAppliance(Appliance appliance) {
    final alreadyExists = _appliances.any((a) => a.id == appliance.id);

    if (alreadyExists) return false;

    _appliances.add(appliance);
    notifyListeners();
    return true;
  }

  // Update
  bool updateAppliance(Appliance updatedAppliance) {
    final index = _appliances.indexWhere((a) => a.id == updatedAppliance.id);

    if (index == -1) return false;

    _appliances[index] = updatedAppliance;
    notifyListeners();
    return true;
  }

  // Delete
  bool deleteAppliance(String id) {
    final index = _appliances.indexWhere((a) => a.id == id);

    if (index == -1) return false;

    _appliances.removeAt(index);
    notifyListeners();
    return true;
  }

  // Toggle ON/OFF
  bool toggleAppliance(String id) {
    final index = _appliances.indexWhere((a) => a.id == id);

    if (index == -1) return false;

    final appliance = _appliances[index];

    final newStatus = appliance.status == ApplianceStatus.on
        ? ApplianceStatus.off
        : ApplianceStatus.on;

    _appliances[index] = appliance.copyWith(status: newStatus);

    notifyListeners();
    return true;
  }
}
