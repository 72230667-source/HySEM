import 'appliance.dart';

enum ScenarioApplianceAction { operate, delay, keepOff }

class EnergyScenario {
  final String id;
  final String name;
  final String description;

  // Each appliance is assigned to one priority group in this scenario.
  final Map<String, AppliancePriority> appliancePriorities;

  // Rules for when the public grid is available.
  final Map<AppliancePriority, ScenarioApplianceAction> gridAvailableRules;

  // Rules for when the public grid is unavailable.
  final Map<AppliancePriority, ScenarioApplianceAction> gridUnavailableRules;

  // Minimum battery percentage to preserve.
  final int batteryReservePercent;

  // Whether weather information should influence decisions.
  final bool useWeatherForecast;

  const EnergyScenario({
    required this.id,
    required this.name,
    required this.description,
    required this.appliancePriorities,
    required this.gridAvailableRules,
    required this.gridUnavailableRules,
    this.batteryReservePercent = 20,
    this.useWeatherForecast = false,
  });

  factory EnergyScenario.create({
    required String id,
    required String name,
    required String description,
    Map<String, AppliancePriority>? appliancePriorities,
  }) {
    return EnergyScenario(
      id: id,
      name: name,
      description: description,
      appliancePriorities: appliancePriorities ?? <String, AppliancePriority>{},
      gridAvailableRules: {
        AppliancePriority.critical: ScenarioApplianceAction.operate,
        AppliancePriority.medium: ScenarioApplianceAction.operate,
        AppliancePriority.low: ScenarioApplianceAction.operate,
      },
      gridUnavailableRules: {
        AppliancePriority.critical: ScenarioApplianceAction.operate,
        AppliancePriority.medium: ScenarioApplianceAction.delay,
        AppliancePriority.low: ScenarioApplianceAction.keepOff,
      },
    );
  }

  EnergyScenario copyWith({
    String? name,
    String? description,
    Map<String, AppliancePriority>? appliancePriorities,
    Map<AppliancePriority, ScenarioApplianceAction>? gridAvailableRules,
    Map<AppliancePriority, ScenarioApplianceAction>? gridUnavailableRules,
    int? batteryReservePercent,
    bool? useWeatherForecast,
  }) {
    return EnergyScenario(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      appliancePriorities: appliancePriorities ?? this.appliancePriorities,
      gridAvailableRules: gridAvailableRules ?? this.gridAvailableRules,
      gridUnavailableRules: gridUnavailableRules ?? this.gridUnavailableRules,
      batteryReservePercent:
          batteryReservePercent ?? this.batteryReservePercent,
      useWeatherForecast: useWeatherForecast ?? this.useWeatherForecast,
    );
  }

  // Convert the scenario into data suitable for future storage.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'appliance_priorities': appliancePriorities.map(
        (key, value) => MapEntry(key, value.name),
      ),
      'grid_available_rules': gridAvailableRules.map(
        (key, value) => MapEntry(key.name, value.name),
      ),
      'grid_unavailable_rules': gridUnavailableRules.map(
        (key, value) => MapEntry(key.name, value.name),
      ),
      'battery_reserve_percent': batteryReservePercent,
      'use_weather_forecast': useWeatherForecast,
    };
  }

  factory EnergyScenario.fromJson(Map<String, dynamic> json) {
    AppliancePriority parsePriority(String value) {
      return AppliancePriority.values.firstWhere(
        (item) => item.name == value,
        orElse: () => AppliancePriority.medium,
      );
    }

    ScenarioApplianceAction parseAction(String value) {
      return ScenarioApplianceAction.values.firstWhere(
        (item) => item.name == value,
        orElse: () => ScenarioApplianceAction.operate,
      );
    }

    final applianceData = Map<String, dynamic>.from(
      json['appliance_priorities'] ?? {},
    );

    final availableData = Map<String, dynamic>.from(
      json['grid_available_rules'] ?? {},
    );

    final unavailableData = Map<String, dynamic>.from(
      json['grid_unavailable_rules'] ?? {},
    );

    return EnergyScenario(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      appliancePriorities: applianceData.map(
        (key, value) => MapEntry(key, parsePriority(value.toString())),
      ),
      gridAvailableRules: availableData.map(
        (key, value) =>
            MapEntry(parsePriority(key), parseAction(value.toString())),
      ),
      gridUnavailableRules: unavailableData.map(
        (key, value) =>
            MapEntry(parsePriority(key), parseAction(value.toString())),
      ),
      batteryReservePercent: json['battery_reserve_percent'] as int? ?? 20,
      useWeatherForecast: json['use_weather_forecast'] as bool? ?? false,
    );
  }
}
