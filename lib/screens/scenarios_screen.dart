import 'package:flutter/material.dart';

import 'appliance.dart';
import 'appliance_store.dart';

class ScenariosScreen extends StatefulWidget {
  const ScenariosScreen({super.key});

  @override
  State<ScenariosScreen> createState() => _ScenariosScreenState();
}

class _ScenariosScreenState extends State<ScenariosScreen> {
  static const Color navy = Color(0xFF17365D);
  static const Color teal = Color(0xFF0D9488);
  static const Color background = Color(0xFFF7F9FC);

  final ApplianceStore _store = ApplianceStore.instance;

  String _activeScenarioId = 'normal';

  final List<_Scenario> _predefinedScenarios = [
    const _Scenario(
      id: 'normal',
      name: 'Normal',
      description: 'Balanced everyday energy usage.',
      icon: Icons.home_outlined,
      color: Color(0xFF0D9488),
      backgroundColor: Color(0xFFEAF5F4),
    ),
    const _Scenario(
      id: 'solar',
      name: 'Solar Saving',
      description: 'Make better use of available solar energy.',
      icon: Icons.wb_sunny_outlined,
      color: Color(0xFFC58A21),
      backgroundColor: Color(0xFFFFF5E3),
    ),
    const _Scenario(
      id: 'battery',
      name: 'Battery Protection',
      description: 'Reduce unnecessary battery discharge.',
      icon: Icons.battery_charging_full,
      color: Color(0xFF315D91),
      backgroundColor: Color(0xFFEAF0FA),
    ),
    const _Scenario(
      id: 'emergency',
      name: 'Emergency',
      description: 'Preserve energy for essential appliances.',
      icon: Icons.warning_amber_outlined,
      color: Color(0xFFC54B4B),
      backgroundColor: Color(0xFFFDECEC),
    ),
  ];

  final List<_Scenario> _customScenarios = [];

  // Each scenario has its own independent appliance groups.
  final Map<String, Map<AppliancePriority, Set<String>>> _scenarioGroups = {};

  // Keeps track of appliances already added to scenario configurations.
  final Set<String> _knownApplianceIds = {};

  List<_Scenario> get _allScenarios => [
    ..._predefinedScenarios,
    ..._customScenarios,
  ];

  _Scenario get _activeScenario {
    return _allScenarios.firstWhere(
      (scenario) => scenario.id == _activeScenarioId,
      orElse: () => _predefinedScenarios.first,
    );
  }

  @override
  void initState() {
    super.initState();

    for (final scenario in _predefinedScenarios) {
      _createScenarioConfiguration(scenario.id);
    }

    _syncAppliances();
    _store.addListener(_onAppliancesChanged);
  }

  @override
  void dispose() {
    _store.removeListener(_onAppliancesChanged);
    super.dispose();
  }

  Map<AppliancePriority, Set<String>> _emptyGroups() {
    return {
      AppliancePriority.critical: <String>{},
      AppliancePriority.medium: <String>{},
      AppliancePriority.low: <String>{},
    };
  }

  void _createScenarioConfiguration(String scenarioId) {
    _scenarioGroups[scenarioId] = _emptyGroups();

    for (final appliance in _store.appliances) {
      _scenarioGroups[scenarioId]![appliance.priority]!.add(appliance.id);
    }
  }

  void _syncAppliances() {
    final currentIds = _store.appliances.map((a) => a.id).toSet();

    // Remove appliances that were deleted from the Appliances page.
    for (final groups in _scenarioGroups.values) {
      for (final ids in groups.values) {
        ids.removeWhere((id) => !currentIds.contains(id));
      }
    }

    // Add newly registered appliances to each scenario,
    // using their default priority as the initial group.
    for (final appliance in _store.appliances) {
      if (_knownApplianceIds.add(appliance.id)) {
        for (final groups in _scenarioGroups.values) {
          groups[appliance.priority]!.add(appliance.id);
        }
      }
    }
  }

  void _onAppliancesChanged() {
    if (!mounted) return;

    setState(_syncAppliances);
  }

  List<Appliance> _appliancesInGroup(
    String scenarioId,
    AppliancePriority priority,
  ) {
    final ids = _scenarioGroups[scenarioId]?[priority] ?? <String>{};

    return _store.appliances
        .where((appliance) => ids.contains(appliance.id))
        .toList();
  }

  String _ruleFor(AppliancePriority priority, String scenarioId) {
    switch (scenarioId) {
      case 'solar':
        switch (priority) {
          case AppliancePriority.critical:
            return 'Protect essential appliances. Use available energy.';
          case AppliancePriority.medium:
            return 'Prefer solar energy when available.';
          case AppliancePriority.low:
            return 'Run when surplus solar energy is available.';
        }

      case 'battery':
        switch (priority) {
          case AppliancePriority.critical:
            return 'Protect essential appliances.';
          case AppliancePriority.medium:
            return 'Limit unnecessary battery usage.';
          case AppliancePriority.low:
            return 'Delay operation when battery energy is low.';
        }

      case 'emergency':
        switch (priority) {
          case AppliancePriority.critical:
            return 'Give these appliances the highest priority.';
          case AppliancePriority.medium:
            return 'Restrict operation when energy is limited.';
          case AppliancePriority.low:
            return 'Keep these appliances off when necessary.';
        }

      default:
        switch (priority) {
          case AppliancePriority.critical:
            return 'Keep essential appliances protected.';
          case AppliancePriority.medium:
            return 'Operate when sufficient energy is available.';
          case AppliancePriority.low:
            return 'Operate when energy is available.';
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scenario = _activeScenario;

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 22),
              _buildActiveScenario(scenario),
              const SizedBox(height: 25),

              _sectionTitle('Available Scenarios'),
              const SizedBox(height: 5),
              const Text(
                'Select the energy strategy you want to use.',
                style: TextStyle(color: Colors.blueGrey, fontSize: 14),
              ),
              const SizedBox(height: 13),

              ..._predefinedScenarios.map(_buildScenarioCard),

              if (_customScenarios.isNotEmpty) ...[
                const SizedBox(height: 22),
                _sectionTitle('My Custom Scenarios'),
                const SizedBox(height: 12),
                ..._customScenarios.map(_buildCustomScenarioCard),
              ],

              const SizedBox(height: 25),
              _buildConfiguration(scenario),
              const SizedBox(height: 22),
              _buildCustomManagement(),
              const SizedBox(height: 18),
              _buildInformationNote(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Scenarios',
                style: TextStyle(
                  color: navy,
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'Choose how HySEM manages your energy.',
                style: TextStyle(color: Colors.blueGrey, fontSize: 14),
              ),
            ],
          ),
        ),
        OutlinedButton.icon(
          onPressed: _showGuide,
          icon: const Icon(Icons.help_outline, size: 19),
          label: const Text('Guide'),
          style: OutlinedButton.styleFrom(
            foregroundColor: navy,
            side: const BorderSide(color: Color(0xFFDCE3EB)),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveScenario(_Scenario scenario) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scenario.backgroundColor,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: scenario.color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle, color: scenario.color),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'CURRENTLY ACTIVE',
                  style: TextStyle(
                    color: scenario.color,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              Icon(scenario.icon, color: scenario.color, size: 38),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      scenario.name,
                      style: const TextStyle(
                        color: navy,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      scenario.description,
                      style: const TextStyle(
                        color: Colors.blueGrey,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: navy,
        fontSize: 21,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildScenarioCard(_Scenario scenario) {
    final active = _activeScenarioId == scenario.id;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: active ? teal : const Color(0xFFE5EAF0),
          width: active ? 2 : 1,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        leading: CircleAvatar(
          backgroundColor: scenario.backgroundColor,
          child: Icon(scenario.icon, color: scenario.color),
        ),
        title: Text(
          scenario.name,
          style: const TextStyle(color: navy, fontWeight: FontWeight.bold),
        ),
        subtitle: Text(scenario.description),
        trailing: active
            ? const Icon(Icons.check_circle, color: teal)
            : TextButton(
                onPressed: () => _selectScenario(scenario),
                child: const Text('Select'),
              ),
      ),
    );
  }

  Widget _buildCustomScenarioCard(_Scenario scenario) {
    final active = _activeScenarioId == scenario.id;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: active ? teal : const Color(0xFFE5EAF0)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFEAF0FA),
          child: Icon(Icons.tune, color: navy),
        ),
        title: Text(
          scenario.name,
          style: const TextStyle(color: navy, fontWeight: FontWeight.bold),
        ),
        subtitle: Text(scenario.description),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'select') {
              _selectScenario(scenario);
            } else if (value == 'edit') {
              _editCustomScenario(scenario);
            } else if (value == 'delete') {
              _deleteCustomScenario(scenario);
            }
          },
          itemBuilder: (context) => [
            if (!active)
              const PopupMenuItem(value: 'select', child: Text('Activate')),
            const PopupMenuItem(value: 'edit', child: Text('Edit')),
            const PopupMenuItem(
              value: 'delete',
              child: Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectScenario(_Scenario scenario) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Activate Scenario?'),
        content: Text('Do you want to activate ${scenario.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: navy,
              foregroundColor: Colors.white,
            ),
            child: const Text('Activate'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    setState(() {
      _activeScenarioId = scenario.id;
    });
  }

  // CONFIGURATION OF THE ACTIVE SCENARIO

  Widget _buildConfiguration(_Scenario scenario) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Configure ${scenario.name}'),
        const SizedBox(height: 5),
        const Text(
          'Choose which appliances belong to each group in this scenario.',
          style: TextStyle(color: Colors.blueGrey, fontSize: 14, height: 1.4),
        ),
        const SizedBox(height: 15),

        _buildGroup(
          scenario,
          AppliancePriority.critical,
          'Critical',
          'Essential appliances that need protection.',
          Icons.shield_outlined,
          const Color(0xFFC54B4B),
          const Color(0xFFFDECEC),
        ),
        const SizedBox(height: 10),

        _buildGroup(
          scenario,
          AppliancePriority.medium,
          'Medium',
          'Important appliances that can be managed.',
          Icons.bolt_outlined,
          const Color(0xFFC58A21),
          const Color(0xFFFFF5E3),
        ),
        const SizedBox(height: 10),

        _buildGroup(
          scenario,
          AppliancePriority.low,
          'Low',
          'Flexible appliances that can be delayed.',
          Icons.more_horiz,
          const Color(0xFF315D91),
          const Color(0xFFEAF0FA),
        ),
      ],
    );
  }

  Widget _buildGroup(
    _Scenario scenario,
    AppliancePriority priority,
    String title,
    String description,
    IconData icon,
    Color color,
    Color groupBackground,
  ) {
    final appliances = _appliancesInGroup(scenario.id, priority);

    final totalPower = appliances.fold<int>(
      0,
      (sum, appliance) => sum + appliance.power,
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE5EAF0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: groupBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: navy,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${appliances.length} appliances · $totalPower W',
                      style: const TextStyle(
                        color: Colors.blueGrey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Manage appliances',
                onPressed: () => _manageGroup(scenario, priority, title),
                icon: const Icon(Icons.edit_outlined, color: navy),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            description,
            style: const TextStyle(color: Colors.blueGrey, fontSize: 13),
          ),
          const SizedBox(height: 9),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: groupBackground.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              _ruleFor(priority, scenario.id),
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 9),
          if (appliances.isEmpty)
            const Text(
              'No appliances assigned yet.',
              style: TextStyle(color: Colors.blueGrey, fontSize: 13),
            )
          else
            ...appliances.map(
              (appliance) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    const Icon(
                      Icons.electrical_services_outlined,
                      color: navy,
                      size: 19,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        appliance.name,
                        style: const TextStyle(
                          color: navy,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Text(
                      '${appliance.power} W',
                      style: const TextStyle(
                        color: Colors.blueGrey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ADD OR REMOVE APPLIANCES FROM A SCENARIO GROUP

  Future<void> _manageGroup(
    _Scenario scenario,
    AppliancePriority priority,
    String groupName,
  ) async {
    if (_store.appliances.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add appliances from the Appliances page first.'),
        ),
      );
      return;
    }

    final groups = _scenarioGroups[scenario.id]!;
    final selected = Set<String>.from(groups[priority]!);

    final result = await showDialog<Set<String>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, updateDialog) {
            return AlertDialog(
              title: Text('Manage $groupName Appliances'),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: _store.appliances.map((appliance) {
                      final isSelected = selected.contains(appliance.id);

                      final assignedElsewhere = groups.entries.any(
                        (entry) =>
                            entry.key != priority &&
                            entry.value.contains(appliance.id),
                      );

                      return CheckboxListTile(
                        value: isSelected,
                        activeColor: teal,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          appliance.name,
                          style: const TextStyle(
                            color: navy,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text('${appliance.power} W'),
                        onChanged: (checked) {
                          updateDialog(() {
                            if (checked == true) {
                              selected.add(appliance.id);
                            } else {
                              selected.remove(appliance.id);
                            }
                          });
                        },
                        secondary: assignedElsewhere && !isSelected
                            ? const Icon(
                                Icons.swap_horiz,
                                color: Colors.blueGrey,
                                size: 19,
                              )
                            : null,
                      );
                    }).toList(),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, Set<String>.from(selected));
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navy,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (!mounted || result == null) return;

    setState(() {
      // Remove selected appliances from other groups in this scenario.
      for (final entry in groups.entries) {
        if (entry.key != priority) {
          entry.value.removeAll(result);
        }
      }

      groups[priority]!
        ..clear()
        ..addAll(result);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$groupName group updated for ${scenario.name}.')),
    );
  }

  // CUSTOM SCENARIOS

  Widget _buildCustomManagement() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF0FA),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          const Icon(Icons.add_circle_outline, color: navy, size: 30),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Create Your Own Scenario',
                  style: TextStyle(
                    color: navy,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Set up your own energy strategy.',
                  style: TextStyle(color: Colors.blueGrey, fontSize: 12),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: _addCustomScenario,
            style: ElevatedButton.styleFrom(
              backgroundColor: navy,
              foregroundColor: Colors.white,
            ),
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<_Scenario?> _showScenarioForm({_Scenario? existing}) async {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final descriptionController = TextEditingController(
      text: existing?.description ?? '',
    );

    String? error;

    final result = await showDialog<_Scenario>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, updateDialog) {
            return AlertDialog(
              title: Text(
                existing == null ? 'Create Scenario' : 'Edit Scenario',
                style: const TextStyle(
                  color: navy,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Scenario name'),
                    const SizedBox(height: 7),
                    TextField(
                      controller: nameController,
                      maxLength: 30,
                      decoration: const InputDecoration(
                        hintText: 'e.g. Vacation Mode',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text('Description'),
                    const SizedBox(height: 7),
                    TextField(
                      controller: descriptionController,
                      maxLength: 100,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'Describe your scenario...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        error!,
                        style: const TextStyle(color: Colors.red, fontSize: 12),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final name = nameController.text.trim();
                    final description = descriptionController.text.trim();

                    if (name.isEmpty || description.isEmpty) {
                      updateDialog(() {
                        error = 'Enter a name and description.';
                      });
                      return;
                    }

                    final duplicate = _allScenarios.any(
                      (item) =>
                          item.id != existing?.id &&
                          item.name.toLowerCase() == name.toLowerCase(),
                    );

                    if (duplicate) {
                      updateDialog(() {
                        error = 'This scenario name already exists.';
                      });
                      return;
                    }

                    Navigator.pop(
                      dialogContext,
                      _Scenario(
                        id:
                            existing?.id ??
                            DateTime.now().microsecondsSinceEpoch.toString(),
                        name: name,
                        description: description,
                        icon: Icons.tune,
                        color: const Color(0xFF315D91),
                        backgroundColor: const Color(0xFFEAF0FA),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navy,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(existing == null ? 'Create' : 'Save'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    descriptionController.dispose();

    return result;
  }

  Future<void> _addCustomScenario() async {
    final scenario = await _showScenarioForm();

    if (!mounted || scenario == null) return;

    setState(() {
      _customScenarios.add(scenario);
      _createScenarioConfiguration(scenario.id);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Scenario created. You can now configure its groups.'),
      ),
    );
  }

  Future<void> _editCustomScenario(_Scenario oldScenario) async {
    final updated = await _showScenarioForm(existing: oldScenario);

    if (!mounted || updated == null) return;

    setState(() {
      final index = _customScenarios.indexWhere(
        (scenario) => scenario.id == oldScenario.id,
      );

      if (index != -1) {
        _customScenarios[index] = updated;
      }
    });
  }

  Future<void> _deleteCustomScenario(_Scenario scenario) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Scenario?'),
        content: Text(
          'Delete "${scenario.name}" and its appliance configuration?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    setState(() {
      _customScenarios.removeWhere((item) => item.id == scenario.id);

      _scenarioGroups.remove(scenario.id);

      if (_activeScenarioId == scenario.id) {
        _activeScenarioId = 'normal';
      }
    });
  }

  // GUIDE

  void _showGuide() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'How Scenarios Work',
          style: TextStyle(color: navy, fontWeight: FontWeight.bold),
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'A scenario tells HySEM how to prioritize your appliances '
                'under different energy conditions.',
                style: TextStyle(height: 1.5),
              ),
              SizedBox(height: 15),
              Text(
                '1. Choose a scenario',
                style: TextStyle(color: navy, fontWeight: FontWeight.bold),
              ),
              Text(
                'Select Normal, Solar Saving, Battery Protection or Emergency.',
              ),
              SizedBox(height: 12),
              Text(
                '2. Configure appliance groups',
                style: TextStyle(color: navy, fontWeight: FontWeight.bold),
              ),
              Text(
                'Use the edit icon beside Critical, Medium or Low '
                'to assign appliances to that group.',
              ),
              SizedBox(height: 12),
              Text(
                '3. Create your own scenario',
                style: TextStyle(color: navy, fontWeight: FontWeight.bold),
              ),
              Text(
                'Create a custom scenario, then configure its groups '
                'separately.',
              ),
              SizedBox(height: 12),
              Text(
                'Important',
                style: TextStyle(color: navy, fontWeight: FontWeight.bold),
              ),
              Text(
                'Each scenario has its own appliance configuration. '
                'Changing one scenario does not change the others.',
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext),
            style: ElevatedButton.styleFrom(
              backgroundColor: navy,
              foregroundColor: Colors.white,
            ),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  Widget _buildInformationNote() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF0FA),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: navy, size: 20),
          SizedBox(width: 9),
          Expanded(
            child: Text(
              'These settings currently configure the app interface only. '
              'Automatic energy management and ESP32 control will be '
              'connected in a later stage.',
              style: TextStyle(color: navy, fontSize: 12, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _Scenario {
  final String id;
  final String name;
  final String description;
  final IconData icon;
  final Color color;
  final Color backgroundColor;

  const _Scenario({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
    required this.backgroundColor,
  });
}
