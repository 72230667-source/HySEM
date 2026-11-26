enum AppliancePriority { critical, medium, low }

enum ApplianceStatus { on, off }

enum ApplianceMode { manual, recommendation, automatic }

enum EnergySource { solar, battery, grid, any }

class Appliance {
  final String id;
  final String name;
  final int power;
  final AppliancePriority priority;
  final ApplianceStatus status;
  final ApplianceMode mode;
  final EnergySource preferredSource;

  const Appliance({
    required this.id,
    required this.name,
    required this.power,
    required this.priority,
    required this.status,
    required this.mode,
    required this.preferredSource,
  });

  Appliance copyWith({
    String? name,
    int? power,
    AppliancePriority? priority,
    ApplianceStatus? status,
    ApplianceMode? mode,
    EnergySource? preferredSource,
  }) {
    return Appliance(
      id: id,
      name: name ?? this.name,
      power: power ?? this.power,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      mode: mode ?? this.mode,
      preferredSource: preferredSource ?? this.preferredSource,
    );
  }
}
