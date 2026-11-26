import 'package:flutter/material.dart';

import 'appliance.dart';
import 'add_appliance_screen.dart';
import 'appliance_store.dart';

class AppliancesScreen extends StatefulWidget {
  const AppliancesScreen({super.key});

  @override
  State<AppliancesScreen> createState() => _AppliancesScreenState();
}

class _AppliancesScreenState extends State<AppliancesScreen> {
  static const Color navy = Color(0xFF17365D);
  static const Color teal = Color(0xFF0D9488);
  static const Color background = Color(0xFFF7F9FC);

  final ApplianceStore _store = ApplianceStore.instance;

  final Set<AppliancePriority> _expandedGroups = {AppliancePriority.critical};

  List<Appliance> get _appliances => _store.appliances;

  @override
  void initState() {
    super.initState();
    _store.addListener(_onStoreChanged);
  }

  void _onStoreChanged() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final running = _store.runningCount;
    final total = _store.totalCount;

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),

              _buildOverview(running, total),
              const SizedBox(height: 26),

              if (_appliances.isNotEmpty) ...[
                _buildSectionTitle(
                  'Energy Recommendations',
                  'Suggestions based on available energy',
                ),
                const SizedBox(height: 12),
                _buildRecommendation(),
                const SizedBox(height: 26),
              ],

              _buildSectionTitle(
                'Priority Groups',
                'Tap a group to view its appliances',
              ),
              const SizedBox(height: 12),

              _buildPriorityGroups(),
              const SizedBox(height: 26),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Appliance List',
                    style: TextStyle(
                      color: navy,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _addAppliance,
                    icon: const Icon(Icons.add, size: 20),
                    label: const Text('Add'),
                    style: TextButton.styleFrom(foregroundColor: teal),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              if (_appliances.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(25),
                    child: Column(
                      children: [
                        Icon(
                          Icons.electrical_services_outlined,
                          size: 42,
                          color: Colors.blueGrey,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No appliances added yet.',
                          style: TextStyle(
                            color: Colors.blueGrey,
                            fontSize: 14,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Tap Add to register your first appliance.',
                          style: TextStyle(
                            color: Colors.blueGrey,
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              else
                ..._appliances.reversed.map(
                  (appliance) => _buildApplianceCard(appliance),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // HEADER

  Widget _buildHeader() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Appliances',
          style: TextStyle(
            color: navy,
            fontSize: 25,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 5),
        Text(
          'Manage your household appliances',
          style: TextStyle(color: Colors.blueGrey, fontSize: 14),
        ),
      ],
    );
  }

  // OVERVIEW

  Widget _buildOverview(int running, int total) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5EAF0)),
      ),
      child: Row(
        children: [
          _overviewItem('Total', '$total', navy),
          _verticalDivider(),
          _overviewItem('Running', '$running', teal),
          _verticalDivider(),
          _overviewItem('Off', '${total - running}', Colors.orange),
        ],
      ),
    );
  }

  Widget _overviewItem(String title, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            style: const TextStyle(color: Colors.blueGrey, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _verticalDivider() {
    return Container(height: 42, width: 1, color: const Color(0xFFE5EAF0));
  }

  // SECTION TITLES

  Widget _buildSectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: navy,
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(color: Colors.blueGrey, fontSize: 13),
        ),
      ],
    );
  }

  // ENERGY RECOMMENDATION

  Widget _buildRecommendation() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF5F4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFB9E2DC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.lightbulb_outline, color: teal, size: 25),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Energy-saving suggestion',
                  style: TextStyle(
                    color: navy,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'The washing machine could operate when sufficient '
            'solar power is available.',
            style: TextStyle(color: Colors.blueGrey, fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 12),
          const Text(
            'Suggested appliance: Washing Machine',
            style: TextStyle(
              color: navy,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Live recommendations will be connected later.',
                    ),
                  ),
                );
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: teal,
                side: const BorderSide(color: teal),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: const Text('View Recommendation'),
            ),
          ),
        ],
      ),
    );
  }

  // PRIORITY GROUPS

  Widget _buildPriorityGroups() {
    return Column(
      children: [
        _priorityGroup(
          'Critical',
          'Essential appliances',
          Colors.red,
          AppliancePriority.critical,
        ),
        const SizedBox(height: 10),
        _priorityGroup(
          'Medium',
          'Normal household appliances',
          Colors.orange,
          AppliancePriority.medium,
        ),
        const SizedBox(height: 10),
        _priorityGroup(
          'Low',
          'Flexible appliances',
          teal,
          AppliancePriority.low,
        ),
      ],
    );
  }

  Widget _priorityGroup(
    String title,
    String subtitle,
    Color color,
    AppliancePriority priority,
  ) {
    final groupAppliances = _appliances
        .where((a) => a.priority == priority)
        .toList();

    final isExpanded = _expandedGroups.contains(priority);

    return Container(
      key: ValueKey('priority-${priority.name}'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5EAF0)),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              setState(() {
                if (isExpanded) {
                  _expandedGroups.remove(priority);
                } else {
                  _expandedGroups.add(priority);
                }
              });
            },
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    height: 38,
                    width: 5,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: navy,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            color: Colors.blueGrey,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${groupAppliances.length}',
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: Colors.blueGrey,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) ...[
            const Divider(height: 1),
            if (groupAppliances.isEmpty)
              const Padding(
                padding: EdgeInsets.all(15),
                child: Text(
                  'No appliances in this group.',
                  style: TextStyle(color: Colors.blueGrey, fontSize: 13),
                ),
              )
            else
              ...groupAppliances.map(
                (appliance) => Padding(
                  key: ValueKey('group-${appliance.id}'),
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: _groupApplianceItem(appliance),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _groupApplianceItem(Appliance appliance) {
    final isOn = appliance.status == ApplianceStatus.on;

    return Row(
      children: [
        Icon(_applianceIcon(appliance.name), color: teal, size: 21),
        const SizedBox(width: 10),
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
          isOn ? 'ON' : 'OFF',
          style: TextStyle(
            color: isOn ? teal : Colors.orange,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  // APPLIANCE CARDS

  Widget _buildApplianceCard(Appliance appliance) {
    final isOn = appliance.status == ApplianceStatus.on;

    return Container(
      key: ValueKey('appliance-${appliance.id}'),
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE5EAF0)),
      ),
      child: Row(
        children: [
          Container(
            height: 46,
            width: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF5F4),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(_applianceIcon(appliance.name), color: teal, size: 25),
          ),
          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appliance.name,
                  style: const TextStyle(
                    color: navy,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${appliance.power} W • '
                  '${_priorityName(appliance.priority)}',
                  style: const TextStyle(color: Colors.blueGrey, fontSize: 12),
                ),
                const SizedBox(height: 5),
                Text(
                  'Mode: ${_modeName(appliance.mode)}',
                  style: const TextStyle(color: Colors.blueGrey, fontSize: 12),
                ),
                const SizedBox(height: 5),
                Text(
                  'Preferred source: '
                  '${_sourceName(appliance.preferredSource)}',
                  style: const TextStyle(color: Colors.blueGrey, fontSize: 12),
                ),
                const SizedBox(height: 5),
                Text(
                  isOn ? 'Currently ON' : 'Currently OFF',
                  style: TextStyle(
                    color: isOn ? teal : Colors.orange,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 4),

          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: () => _editAppliance(appliance.id),
                    icon: const Icon(Icons.edit_outlined),
                    color: navy,
                    tooltip: 'Edit',
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    padding: EdgeInsets.zero,
                  ),
                  IconButton(
                    onPressed: () =>
                        _deleteAppliance(appliance.id, appliance.name),
                    icon: const Icon(Icons.delete_outline),
                    color: Colors.red,
                    tooltip: 'Delete',
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
              Switch(
                value: isOn,
                activeThumbColor: teal,
                onChanged: (_) {
                  _toggleAppliance(appliance.id);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  // APPLIANCE ICONS

  IconData _applianceIcon(String name) {
    switch (name.toLowerCase()) {
      case 'refrigerator':
        return Icons.kitchen_outlined;
      case 'lighting':
        return Icons.lightbulb_outline;
      case 'television':
        return Icons.tv_outlined;
      case 'washing machine':
        return Icons.local_laundry_service_outlined;
      default:
        return Icons.electrical_services;
    }
  }

  // DISPLAY NAMES

  String _priorityName(AppliancePriority priority) {
    switch (priority) {
      case AppliancePriority.critical:
        return 'Critical';
      case AppliancePriority.medium:
        return 'Medium';
      case AppliancePriority.low:
        return 'Low';
    }
  }

  String _modeName(ApplianceMode mode) {
    switch (mode) {
      case ApplianceMode.manual:
        return 'Manual';
      case ApplianceMode.recommendation:
        return 'Recommendation';
      case ApplianceMode.automatic:
        return 'Automatic';
    }
  }

  String _sourceName(EnergySource source) {
    switch (source) {
      case EnergySource.solar:
        return 'Solar';
      case EnergySource.battery:
        return 'Battery';
      case EnergySource.grid:
        return 'Public Grid';
      case EnergySource.any:
        return 'Any Available';
    }
  }

  // TOGGLE APPLIANCE

  void _toggleAppliance(String id) {
    final success = _store.toggleAppliance(id);

    if (!mounted) return;

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This appliance is no longer available.')),
      );
    }
  }

  // ADD APPLIANCE

  Future<void> _addAppliance() async {
    final newAppliance = await Navigator.push<Appliance>(
      context,
      MaterialPageRoute(builder: (_) => const AddApplianceScreen()),
    );

    if (!mounted || newAppliance == null) return;

    final added = _store.addAppliance(newAppliance);

    if (!added) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This appliance already exists.')),
      );
    }
  }

  // EDIT APPLIANCE

  Future<void> _editAppliance(String id) async {
    final appliance = _store.getApplianceById(id);

    if (appliance == null) return;

    final updatedAppliance = await Navigator.push<Appliance>(
      context,
      MaterialPageRoute(
        builder: (_) => AddApplianceScreen(appliance: appliance),
      ),
    );

    if (!mounted || updatedAppliance == null) return;

    final updated = _store.updateAppliance(updatedAppliance);

    if (!updated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This appliance could not be updated.')),
      );
    }
  }

  // DELETE APPLIANCE

  Future<void> _deleteAppliance(String id, String name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Appliance'),
          content: Text('Are you sure you want to delete $name?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirm != true) return;

    final deleted = _store.deleteAppliance(id);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          deleted
              ? '$name deleted successfully.'
              : '$name was already deleted.',
        ),
      ),
    );
  }
}
