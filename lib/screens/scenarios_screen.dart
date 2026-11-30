import 'package:flutter/material.dart';

import 'appliance.dart';
import 'appliance_store.dart';
import 'scenario.dart';
import 'scenario_store.dart';

class ScenariosScreen extends StatefulWidget {
  const ScenariosScreen({super.key});

  @override
  State<ScenariosScreen> createState() => _ScenariosScreenState();
}

class _ScenariosScreenState extends State<ScenariosScreen> {
  static const Color navy = Color(0xFF17365D);
  static const Color teal = Color(0xFF0D9488);
  static const Color background = Color(0xFFF7F9FC);

  final ScenarioStore _store = ScenarioStore.instance;

  @override
  void initState() {
    super.initState();
    _store.addListener(_refresh);
    ApplianceStore.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    _store.removeListener(_refresh);
    ApplianceStore.instance.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final scenarios = _store.scenarios;
    final active = _store.activeScenario;

    return Scaffold(
      backgroundColor: background,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createScenario,
        backgroundColor: navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Create Scenario'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Scenarios',
                          style: TextStyle(
                            fontSize: 27,
                            fontWeight: FontWeight.bold,
                            color: navy,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Create your own energy management plans.',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Scenario guide',
                    onPressed: _showGuide,
                    icon: const Icon(
                      Icons.menu_book_rounded,
                      color: teal,
                      size: 27,
                    ),
                  ),
                ],
              ),
            ),
            if (active != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _activeCard(active),
              ),
            Expanded(
              child: scenarios.isEmpty
                  ? _emptyState()
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
                      itemCount: scenarios.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        return _scenarioCard(scenarios[index]);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _activeCard(EnergyScenario scenario) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFE5F4F1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: teal.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: teal, size: 25),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Active Scenario',
                  style: TextStyle(
                    color: teal,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  scenario.name,
                  style: const TextStyle(
                    color: navy,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: _store.deactivateScenario,
            child: const Text('Deactivate'),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 125,
              width: 125,
              decoration: BoxDecoration(
                color: const Color(0xFFE5F4F1),
                borderRadius: BorderRadius.circular(35),
              ),
              child: const Icon(Icons.tune_rounded, size: 65, color: teal),
            ),
            const SizedBox(height: 24),
            const Text(
              'Your Energy, Your Rules',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: navy,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Create a scenario to decide how your appliances '
              'should behave when energy conditions change.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.6,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 22),
            OutlinedButton.icon(
              onPressed: _showGuide,
              icon: const Icon(Icons.lightbulb_outline),
              label: const Text('Explore the Guide'),
              style: OutlinedButton.styleFrom(
                foregroundColor: teal,
                side: const BorderSide(color: teal),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 13,
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'No scenarios have been created yet.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _scenarioCard(EnergyScenario scenario) {
    final isActive = _store.activeScenarioId == scenario.id;
    final assigned = scenario.appliancePriorities.length;
    final total = ApplianceStore.instance.totalCount;

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isActive ? teal : Colors.grey.shade200,
          width: isActive ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  scenario.name,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
              ),
              if (isActive) const Icon(Icons.check_circle, color: teal),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') _editScenario(scenario);
                  if (value == 'delete') _deleteScenario(scenario);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ],
          ),
          if (scenario.description.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              scenario.description,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
          ],
          const SizedBox(height: 13),
          Row(
            children: [
              const Icon(Icons.devices_other, size: 17, color: teal),
              const SizedBox(width: 7),
              Text(
                '$assigned / $total appliances assigned',
                style: const TextStyle(fontSize: 12, color: navy),
              ),
              const Spacer(),
              Text(
                'Battery reserve: ${scenario.batteryReservePercent}%',
                style: const TextStyle(fontSize: 12, color: navy),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: isActive
                ? OutlinedButton(
                    onPressed: _store.deactivateScenario,
                    child: const Text('Deactivate'),
                  )
                : ElevatedButton(
                    onPressed: assigned == total && total > 0
                        ? () => _activateScenario(scenario)
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: navy,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Activate Scenario'),
                  ),
          ),
          if (!isActive && (assigned != total || total == 0))
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Text(
                total == 0
                    ? 'Add appliances before activating this scenario.'
                    : 'Assign all appliances before activating.',
                style: const TextStyle(fontSize: 11, color: Colors.orange),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _createScenario() async {
    final result = await Navigator.push<EnergyScenario>(
      context,
      MaterialPageRoute(builder: (_) => const ScenarioEditorScreen()),
    );

    if (result == null) return;

    if (!_store.addScenario(result)) {
      _showMessage('A scenario with this name already exists.');
    }
  }

  Future<void> _editScenario(EnergyScenario scenario) async {
    final result = await Navigator.push<EnergyScenario>(
      context,
      MaterialPageRoute(
        builder: (_) => ScenarioEditorScreen(scenario: scenario),
      ),
    );

    if (result == null) return;

    if (!_store.updateScenario(result)) {
      _showMessage('A scenario with this name already exists.');
    }
  }

  void _activateScenario(EnergyScenario scenario) {
    final success = _store.activateScenario(scenario.id);
    if (!success) {
      _showMessage('Could not activate this scenario.');
    }
  }

  Future<void> _deleteScenario(EnergyScenario scenario) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Scenario?'),
        content: Text('Delete "${scenario.name}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      _store.deleteScenario(scenario.id);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _showGuide() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ScenarioGuideScreen()),
    );
  }
}

class ScenarioGuideScreen extends StatelessWidget {
  const ScenarioGuideScreen({super.key});

  static const Color navy = Color(0xFF17365D);
  static const Color teal = Color(0xFF0D9488);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        title: const Text('Scenario Guide'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [navy, Color(0xFF286A83)]),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.energy_savings_leaf, color: Colors.white, size: 38),
                SizedBox(height: 16),
                Text(
                  'Design Your Energy Strategy',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 9),
                Text(
                  'A scenario is a set of rules that tells HySEM '
                  'how to prioritize your appliances under different '
                  'energy conditions.',
                  style: TextStyle(color: Colors.white, height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          _guideSection(
            '1. Organize your appliances',
            'Choose how important each appliance is in this scenario.',
            [
              _guidePriority(
                Icons.priority_high,
                'Critical',
                'Essential appliances, such as a refrigerator.',
                const Color(0xFFD9534F),
              ),
              _guidePriority(
                Icons.remove,
                'Medium',
                'Useful appliances, such as lighting or a television.',
                const Color(0xFFE4A33B),
              ),
              _guidePriority(
                Icons.low_priority,
                'Low',
                'Flexible appliances, such as a washing machine.',
                teal,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _guideSection(
            '2. Understand grid conditions',
            'You can set different behavior depending on whether '
                'public electricity is available.',
            [
              _guidePriority(
                Icons.electrical_services,
                'Grid available',
                'Choose how each priority group should behave when '
                    'public electricity is available.',
                teal,
              ),
              _guidePriority(
                Icons.battery_alert,
                'Grid unavailable',
                'Choose which appliances operate, wait, or stay off '
                    'when public electricity is unavailable.',
                navy,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _guideSection(
            '3. Protect your battery',
            'Set a minimum battery percentage to preserve. '
                'HySEM can use this setting when applying scenario rules.',
            [
              _guidePriority(
                Icons.battery_charging_full,
                'Battery reserve',
                'For example, a 20% reserve means keeping that '
                    'percentage available as a protection target.',
                teal,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _guideSection(
            '4. Optional weather forecast',
            'Enable weather information if you want future energy '
                'decisions to consider expected solar conditions.',
            [
              _guidePriority(
                Icons.cloud,
                'Weather',
                'Cloud forecasts can help estimate solar availability.',
                navy,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _guideSection(
            'Example ideas',
            'These are examples to inspire your own scenarios. '
                'They are not added automatically.',
            [
              _guidePriority(
                Icons.home,
                'Family Evening',
                'Keep essential appliances operating while delaying '
                    'flexible loads.',
                teal,
              ),
              _guidePriority(
                Icons.beach_access,
                'Vacation',
                'Keep only essential appliances operating.',
                navy,
              ),
              _guidePriority(
                Icons.battery_saver,
                'Battery Protection',
                'Preserve battery charge when grid electricity is absent.',
                const Color(0xFFE4A33B),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF4DF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'Important: Scenario settings are currently stored '
              'in the app only. Real appliance control through ESP32 '
              'will be connected later. Critical priority does not '
              'override battery, inverter, or electrical safety limits.',
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: Color(0xFF76521C),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _guideSection(
    String title,
    String description,
    List<Widget> children,
  ) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: navy,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            description,
            style: const TextStyle(
              color: Colors.black54,
              height: 1.45,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  static Widget _guidePriority(
    IconData icon,
    String title,
    String description,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: color.withOpacity(0.12),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ScenarioEditorScreen extends StatefulWidget {
  final EnergyScenario? scenario;

  const ScenarioEditorScreen({super.key, this.scenario});

  @override
  State<ScenarioEditorScreen> createState() => _ScenarioEditorScreenState();
}

class _ScenarioEditorScreenState extends State<ScenarioEditorScreen> {
  static const Color navy = Color(0xFF17365D);
  static const Color teal = Color(0xFF0D9488);

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();

  final Map<String, AppliancePriority> _assignments = {};

  final Map<AppliancePriority, ScenarioApplianceAction> _gridAvailable = {
    AppliancePriority.critical: ScenarioApplianceAction.operate,
    AppliancePriority.medium: ScenarioApplianceAction.operate,
    AppliancePriority.low: ScenarioApplianceAction.operate,
  };

  final Map<AppliancePriority, ScenarioApplianceAction> _gridUnavailable = {
    AppliancePriority.critical: ScenarioApplianceAction.operate,
    AppliancePriority.medium: ScenarioApplianceAction.delay,
    AppliancePriority.low: ScenarioApplianceAction.keepOff,
  };

  int _batteryReserve = 20;
  bool _useWeather = false;

  List<Appliance> get _appliances => ApplianceStore.instance.appliances;

  @override
  void initState() {
    super.initState();

    final scenario = widget.scenario;
    if (scenario == null) return;

    _nameController.text = scenario.name;
    _descriptionController.text = scenario.description;
    _assignments.addAll(scenario.appliancePriorities);
    _gridAvailable.addAll(scenario.gridAvailableRules);
    _gridUnavailable.addAll(scenario.gridUnavailableRules);
    _batteryReserve = scenario.batteryReservePercent;
    _useWeather = scenario.useWeatherForecast;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        title: Text(
          widget.scenario == null ? 'Create Scenario' : 'Edit Scenario',
        ),
        backgroundColor: navy,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            _sectionTitle('1. Scenario details'),
            _card(
              Column(
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Scenario name',
                      hintText: 'Example: Family Evening',
                      prefixIcon: Icon(Icons.edit),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Enter a scenario name.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      hintText: 'What is this scenario for?',
                      prefixIcon: Icon(Icons.notes),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            _sectionTitle('2. Assign appliance priorities'),
            _card(
              _appliances.isEmpty
                  ? const Text(
                      'No appliances added yet. Add appliances first '
                      'from the Appliances page.',
                      style: TextStyle(color: Colors.black54),
                    )
                  : Column(
                      children: [
                        const Text(
                          'Every appliance must belong to one priority group.',
                          style: TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                        const SizedBox(height: 12),
                        ..._appliances.map(_applianceAssignment),
                      ],
                    ),
            ),
            const SizedBox(height: 22),
            _sectionTitle('3. Grid behavior'),
            _card(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'When public grid is available',
                    style: TextStyle(fontWeight: FontWeight.bold, color: teal),
                  ),
                  const SizedBox(height: 8),
                  ...AppliancePriority.values.map(
                    (priority) => _ruleDropdown(priority, _gridAvailable),
                  ),
                  const Divider(height: 28),
                  const Text(
                    'When public grid is unavailable',
                    style: TextStyle(fontWeight: FontWeight.bold, color: navy),
                  ),
                  const SizedBox(height: 8),
                  ...AppliancePriority.values.map(
                    (priority) => _ruleDropdown(priority, _gridUnavailable),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            _sectionTitle('4. Energy protection'),
            _card(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Minimum battery reserve',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Text(
                        '$_batteryReserve%',
                        style: const TextStyle(
                          color: teal,
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: _batteryReserve.toDouble(),
                    min: 0,
                    max: 100,
                    divisions: 20,
                    activeColor: teal,
                    label: '$_batteryReserve%',
                    onChanged: (value) {
                      setState(() => _batteryReserve = value.round());
                    },
                  ),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _useWeather,
                    activeColor: teal,
                    title: const Text('Use weather forecast'),
                    subtitle: const Text(
                      'Consider expected solar conditions in future decisions.',
                      style: TextStyle(fontSize: 12),
                    ),
                    onChanged: (value) {
                      setState(() => _useWeather = value);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _saveScenario,
                icon: const Icon(Icons.check),
                label: const Text(
                  'Save Scenario',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: navy,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'These settings configure the app only. Real hardware '
              'control will be connected later.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.bold,
          color: navy,
        ),
      ),
    );
  }

  Widget _card(Widget child) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: child,
    );
  }

  Widget _applianceAssignment(Appliance appliance) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          const Icon(Icons.electrical_services, color: teal),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appliance.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  '${appliance.power} W',
                  style: const TextStyle(color: Colors.grey, fontSize: 11),
                ),
              ],
            ),
          ),
          DropdownButton<AppliancePriority>(
            value: _assignments[appliance.id],
            hint: const Text('Assign'),
            underline: const SizedBox(),
            items: AppliancePriority.values.map((priority) {
              return DropdownMenuItem(
                value: priority,
                child: Text(_priorityName(priority)),
              );
            }).toList(),
            onChanged: (value) {
              if (value == null) return;
              setState(() => _assignments[appliance.id] = value);
            },
          ),
        ],
      ),
    );
  }

  Widget _ruleDropdown(
    AppliancePriority priority,
    Map<AppliancePriority, ScenarioApplianceAction> rules,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(_priorityName(priority))),
          DropdownButton<ScenarioApplianceAction>(
            value: rules[priority],
            underline: const SizedBox(),
            items: ScenarioApplianceAction.values.map((action) {
              return DropdownMenuItem(
                value: action,
                child: Text(_actionName(action)),
              );
            }).toList(),
            onChanged: (value) {
              if (value == null) return;
              setState(() => rules[priority] = value);
            },
          ),
        ],
      ),
    );
  }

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

  String _actionName(ScenarioApplianceAction action) {
    switch (action) {
      case ScenarioApplianceAction.operate:
        return 'Operate';
      case ScenarioApplianceAction.delay:
        return 'Delay';
      case ScenarioApplianceAction.keepOff:
        return 'Keep Off';
    }
  }

  void _saveScenario() {
    if (!_formKey.currentState!.validate()) return;

    final missing = _appliances.where(
      (appliance) => !_assignments.containsKey(appliance.id),
    );

    if (missing.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please assign every appliance to a priority group.'),
        ),
      );
      return;
    }

    final scenario = EnergyScenario(
      id:
          widget.scenario?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      appliancePriorities: Map<String, AppliancePriority>.from(_assignments),
      gridAvailableRules: Map<AppliancePriority, ScenarioApplianceAction>.from(
        _gridAvailable,
      ),
      gridUnavailableRules:
          Map<AppliancePriority, ScenarioApplianceAction>.from(
            _gridUnavailable,
          ),
      batteryReservePercent: _batteryReserve,
      useWeatherForecast: _useWeather,
    );

    Navigator.pop(context, scenario);
  }
}
