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
  static const Color forestGreen = Color(0xFF183D32);
  static const Color gold = Color(0xFFB89A58);
  static const Color cream = Color(0xFFF2EBDD);
  static const Color charcoal = Color(0xFF536057);
  static const Color cardColor = Color(0xFFFAF8F1);
  static const Color borderColor = Color(0xFFE5DDCA);
  static const Color softGreen = Color(0xFFE7EEE7);
  static const Color softGold = Color(0xFFF2EBD9);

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
      backgroundColor: cream,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),

              _buildOverview(running, total),
              const SizedBox(height: 28),

              _buildSectionTitle(
                'Energy Recommendations',
                'Suggestions for managing household energy',
              ),
              const SizedBox(height: 12),
              _buildRecommendation(),
              const SizedBox(height: 28),

              _buildSectionTitle(
                'Priority Groups',
                'Organize appliances by their importance',
              ),
              const SizedBox(height: 12),
              _buildPriorityGroups(),
              const SizedBox(height: 28),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Appliance List',
                    style: TextStyle(
                      color: forestGreen,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _store.isLoading ? null : _addAppliance,
                    icon: const Icon(Icons.add, size: 19),
                    label: const Text(
                      'Add Appliance',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    style: TextButton.styleFrom(foregroundColor: forestGreen),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (_store.isLoading && _appliances.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(25),
                    child: CircularProgressIndicator(color: forestGreen),
                  ),
                )
              else if (_appliances.isEmpty)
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
            color: forestGreen,
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 6),
        Text(
          'Manage your household appliances',
          style: TextStyle(color: charcoal, fontSize: 14),
        ),
      ],
    );
  }

  // OVERVIEW

  Widget _buildOverview(int running, int total) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          _overviewItem('Total', '$total', forestGreen),
          _verticalDivider(),
          _overviewItem('Running', '$running', forestGreen),
          _verticalDivider(),
          _overviewItem('Off', '${total - running}', gold),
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
              fontSize: 27,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(title, style: const TextStyle(color: charcoal, fontSize: 13)),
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
            color: forestGreen,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 5),
        Text(subtitle, style: const TextStyle(color: charcoal, fontSize: 13)),
      ],
    );
  }

  // ENERGY RECOMMENDATIONS

  Widget _buildRecommendation() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: softGold,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.lightbulb_outline,
                  color: forestGreen,
                  size: 21,
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Text(
                  'Smart Energy Suggestions',
                  style: TextStyle(
                    color: forestGreen,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: softGreen,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'COMING LATER',
                  style: TextStyle(
                    color: forestGreen,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'HySEM will suggest the best time to use appliances '
            'based on solar production, battery level, grid '
            'availability, and appliance priorities.',
            style: TextStyle(color: charcoal, fontSize: 13, height: 1.6),
          ),
          const SizedBox(height: 12),
          Container(height: 1, color: borderColor),
          const SizedBox(height: 10),
          const Row(
            children: [
              Icon(Icons.info_outline, size: 16, color: gold),
              SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Live recommendations are not connected yet.',
                  style: TextStyle(
                    color: charcoal,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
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
          'Essential household appliances',
          forestGreen,
          AppliancePriority.critical,
        ),
        const SizedBox(height: 10),
        _priorityGroup(
          'Medium',
          'Regular household appliances',
          gold,
          AppliancePriority.medium,
        ),
        const SizedBox(height: 10),
        _priorityGroup(
          'Low',
          'Flexible appliances',
          charcoal,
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
        color: cardColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(15),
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
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
              child: Row(
                children: [
                  Container(
                    height: 38,
                    width: 4,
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
                            color: forestGreen,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: const TextStyle(color: charcoal, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${groupAppliances.length}',
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: charcoal,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) ...[
            Divider(height: 1, color: borderColor),
            if (groupAppliances.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'No appliances in this group.',
                  style: TextStyle(color: charcoal, fontSize: 13),
                ),
              )
            else
              ...groupAppliances.map(
                (appliance) => Padding(
                  key: ValueKey('group-${appliance.id}'),
                  padding: const EdgeInsets.fromLTRB(15, 11, 15, 11),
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
        Expanded(
          child: Text(
            appliance.name,
            style: const TextStyle(
              color: forestGreen,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
        Text(
          isOn ? 'ON' : 'OFF',
          style: TextStyle(
            color: isOn ? forestGreen : gold,
            fontWeight: FontWeight.bold,
            fontSize: 11,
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
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  color: softGreen,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  _applianceIcon(appliance.name),
                  color: forestGreen,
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
                        color: forestGreen,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${appliance.power} W  •  '
                      '${_priorityName(appliance.priority)} Priority',
                      style: const TextStyle(color: charcoal, fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    _powerClassificationLabel(appliance),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Column(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _actionIconButton(
                        icon: Icons.edit_outlined,
                        color: forestGreen,
                        tooltip: 'Edit',
                        onPressed: () => _editAppliance(appliance.id),
                      ),
                      _actionIconButton(
                        icon: Icons.delete_outline,
                        color: gold,
                        tooltip: 'Delete',
                        onPressed: () =>
                            _deleteAppliance(appliance.id, appliance.name),
                      ),
                    ],
                  ),
                  Switch(
                    value: isOn,
                    activeThumbColor: forestGreen,
                    activeTrackColor: softGreen,
                    inactiveThumbColor: Colors.white,
                    inactiveTrackColor: borderColor,
                    onChanged: (_) {
                      _toggleAppliance(appliance.id);
                    },
                  ),
                ],
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 13),
            child: Divider(height: 1, color: borderColor),
          ),
          _detailRow('Management mode', _modeName(appliance.mode)),
          const SizedBox(height: 9),
          _detailRow(
            'Preferred source',
            _sourceName(appliance.preferredSource),
          ),
          const SizedBox(height: 9),
          _detailRow(
            'Current status',
            isOn ? 'Currently ON' : 'Currently OFF',
            valueColor: isOn ? forestGreen : gold,
          ),
        ],
      ),
    );
  }

  Widget _powerClassificationLabel(Appliance appliance) {
    final isHighPower = appliance.isHighPower;

    final label = isHighPower ? 'High Power' : 'Normal Power';
    final color = isHighPower ? gold : forestGreen;
    final fill = isHighPower ? softGold : softGreen;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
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
      icon: Icon(icon, size: 20),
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
        Text(label, style: const TextStyle(color: charcoal, fontSize: 12)),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: valueColor ?? forestGreen,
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
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.electrical_services_outlined,
            size: 42,
            color: forestGreen,
          ),
          SizedBox(height: 14),
          Text(
            'No appliances added yet',
            style: TextStyle(
              color: forestGreen,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 7),
          Text(
            'Add your household appliances to start '
            'managing their energy usage.',
            style: TextStyle(color: charcoal, fontSize: 13, height: 1.5),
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

  Future<void> _toggleAppliance(String id) async {
    try {
      final success = await _store.toggleAppliance(id);

      if (!mounted) return;

      if (!success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('This appliance is no longer available.'),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update appliance: $error')),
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

    try {
      final added = await _store.addAppliance(newAppliance);

      if (!mounted) return;

      if (!added) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This appliance already exists.')),
        );
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save appliance: $error')),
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

    try {
      final updated = await _store.updateAppliance(updatedAppliance);

      if (!mounted) return;

      if (!updated) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This appliance could not be updated.')),
        );
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update appliance: $error')),
      );
    }
  }

  // DELETE APPLIANCE

  Future<void> _deleteAppliance(String id, String name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardColor,
          title: const Text(
            'Delete Appliance',
            style: TextStyle(color: forestGreen),
          ),
          content: Text(
            'Are you sure you want to delete $name?',
            style: const TextStyle(color: charcoal),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel', style: TextStyle(color: charcoal)),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: TextButton.styleFrom(foregroundColor: gold),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirm != true) return;

    try {
      final deleted = await _store.deleteAppliance(id);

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
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete appliance: $error')),
      );
    }
  }
}
