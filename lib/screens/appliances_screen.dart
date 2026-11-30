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
  static const Color borderColor = Color(0xFFE5EAF0);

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
              const SizedBox(height: 22),

              _buildOverview(running, total),
              const SizedBox(height: 26),

              _buildSectionTitle(
                'Energy Recommendations',
                'Suggestions for managing household energy',
              ),
              const SizedBox(height: 12),
              _buildRecommendation(),
              const SizedBox(height: 26),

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
                _buildEmptyState()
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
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
    return Container(height: 42, width: 1, color: borderColor);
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

  // ENERGY RECOMMENDATIONS

  Widget _buildRecommendation() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: borderColor),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_outline, color: teal, size: 23),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Smart Energy Suggestions',
                  style: TextStyle(
                    color: navy,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                'COMING LATER',
                style: TextStyle(
                  color: Colors.blueGrey,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: 11),
          Text(
            'HySEM will provide suggestions based on solar production, '
            'battery level, grid availability, and appliance priorities.',
            style: TextStyle(color: Colors.blueGrey, fontSize: 13, height: 1.5),
          ),
          SizedBox(height: 10),
          Text(
            'Live energy recommendations are not connected yet.',
            style: TextStyle(
              color: navy,
              fontSize: 12,
              fontWeight: FontWeight.w600,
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
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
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
                  padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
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
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF5F4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _applianceIcon(appliance.name),
                  color: teal,
                  size: 25,
                ),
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
                      '${appliance.power} W  •  '
                      '${_priorityName(appliance.priority)}',
                      style: const TextStyle(
                        color: Colors.blueGrey,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 7),
                    _powerClassificationLabel(appliance),
                  ],
                ),
              ),

              const SizedBox(width: 5),

              Column(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _actionIconButton(
                        icon: Icons.edit_outlined,
                        color: navy,
                        tooltip: 'Edit',
                        onPressed: () => _editAppliance(appliance.id),
                      ),
                      _actionIconButton(
                        icon: Icons.delete_outline,
                        color: Colors.red,
                        tooltip: 'Delete',
                        onPressed: () =>
                            _deleteAppliance(appliance.id, appliance.name),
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

          const Divider(height: 22),

          _detailRow('Management mode', _modeName(appliance.mode)),
          const SizedBox(height: 7),
          _detailRow(
            'Preferred source',
            _sourceName(appliance.preferredSource),
          ),
          const SizedBox(height: 7),
          _detailRow(
            'Current status',
            isOn ? 'Currently ON' : 'Currently OFF',
            valueColor: isOn ? teal : Colors.orange,
          ),
        ],
      ),
    );
  }

  Widget _powerClassificationLabel(Appliance appliance) {
    final isHighPower = appliance.isHighPower;

    final label = isHighPower ? 'High Power' : 'Normal Power';

    final color = isHighPower ? const Color(0xFFB76A12) : teal;

    final fill = isHighPower
        ? const Color(0xFFFFF4E5)
        : const Color(0xFFEAF5F4);

    final outline = isHighPower
        ? const Color(0xFFE8B86D)
        : const Color(0xFFB7DFD9);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isHighPower ? Icons.bolt : Icons.check_circle_outline,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionIconButton({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon, size: 21),
      color: color,
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 34, minHeight: 36),
      padding: EdgeInsets.zero,
    );
  }

  Widget _detailRow(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.blueGrey, fontSize: 12),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: valueColor ?? navy,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  // EMPTY STATE

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: borderColor),
      ),
      child: const Column(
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
              color: navy,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Tap Add to register your first appliance.',
            style: TextStyle(color: Colors.blueGrey, fontSize: 12),
            textAlign: TextAlign.center,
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
      case 'air conditioner':
        return Icons.ac_unit;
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
