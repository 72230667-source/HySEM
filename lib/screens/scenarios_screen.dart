import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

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
  static const Color forestGreen = Color(0xFF183D32);
  static const Color gold = Color(0xFFB89A58);
  static const Color background = Color(0xFFF6F3EA);
  static const Color cardColor = Color(0xFFFAF8F1);
  static const Color charcoal = Color(0xFF536057);
  static const Color borderColor = Color(0xFFE5DDCA);
  static const Color softGreen = Color(0xFFE7EEE7);

  final ScenarioStore _store = ScenarioStore.instance;

  bool _isPageLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    _store.addListener(_refresh);
    ApplianceStore.instance.addListener(_refresh);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _initializeScenarios();
      }
    });
  }

  @override
  void dispose() {
    _store.removeListener(_refresh);
    ApplianceStore.instance.removeListener(_refresh);
    super.dispose();
  }

  Future<void> _initializeScenarios() async {
    try {
      await ApplianceStore.instance.initialize();
      await _store.initialize();
    } catch (error) {
      if (mounted) _showMessage('Could not load scenarios: $error');
    } finally {
      if (mounted) setState(() => _isPageLoading = false);
    }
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
        onPressed: _isPageLoading || _isSaving ? null : _createScenario,
        backgroundColor: forestGreen,
        foregroundColor: Colors.white,
        elevation: 2,
        icon: const Icon(Icons.add),
        label: const Text(
          'Create Scenario',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 14, 16),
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
                            color: forestGreen,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Set how your home uses energy.',
                          style: TextStyle(
                            fontSize: 13,
                            color: charcoal.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Scenario guide',
                    onPressed: _showGuide,
                    style: IconButton.styleFrom(
                      backgroundColor: softGreen,
                      foregroundColor: forestGreen,
                    ),
                    icon: const Icon(Icons.menu_book_outlined),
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
              child: _isPageLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: forestGreen),
                    )
                  : scenarios.isEmpty
                  ? _emptyState()
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 100),
                      itemCount: scenarios.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 13),
                      itemBuilder: (context, index) =>
                          _scenarioCard(scenarios[index]),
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: forestGreen,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            height: 40,
            width: 40,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.check_circle_outline,
              color: Color(0xFFD9C18D),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'CURRENTLY ACTIVE',
                  style: TextStyle(
                    color: Color(0xFFD9C18D),
                    fontSize: 10,
                    letterSpacing: 1,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  scenario.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: _isSaving ? null : _deactivateScenario,
            style: TextButton.styleFrom(foregroundColor: Colors.white),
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
              height: 105,
              width: 105,
              decoration: BoxDecoration(
                color: softGreen,
                borderRadius: BorderRadius.circular(28),
              ),
              child: const Icon(
                Icons.tune_rounded,
                size: 48,
                color: forestGreen,
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Your Energy, Your Rules',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: forestGreen,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Create a scenario to decide how your appliances '
              'should behave when energy conditions change.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, height: 1.6, color: charcoal),
            ),
            const SizedBox(height: 22),
            OutlinedButton.icon(
              onPressed: _showGuide,
              icon: const Icon(Icons.menu_book_outlined),
              label: const Text('Explore the Guide'),
              style: OutlinedButton.styleFrom(
                foregroundColor: forestGreen,
                side: const BorderSide(color: forestGreen),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 13,
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'No scenarios have been created yet.',
              style: TextStyle(fontSize: 12, color: charcoal),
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
        color: cardColor,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: isActive ? forestGreen : borderColor,
          width: isActive ? 1.5 : 1,
        ),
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
                    color: forestGreen,
                  ),
                ),
              ),
              if (isActive)
                const Padding(
                  padding: EdgeInsets.only(right: 5),
                  child: Icon(Icons.check_circle, color: forestGreen, size: 21),
                ),
              PopupMenuButton<String>(
                enabled: !_isSaving,
                icon: const Icon(Icons.more_horiz, color: charcoal),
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
            const SizedBox(height: 4),
            Text(
              scenario.description,
              style: const TextStyle(
                color: charcoal,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],

          const SizedBox(height: 15),
          const Divider(color: borderColor, height: 1),
          const SizedBox(height: 13),

          Row(
            children: [
              const Icon(Icons.devices_outlined, size: 17, color: forestGreen),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  '$assigned / $total appliances assigned',
                  style: const TextStyle(fontSize: 12, color: charcoal),
                ),
              ),
              const Icon(Icons.battery_charging_full, size: 16, color: gold),
              const SizedBox(width: 5),
              Text(
                '${scenario.batteryReservePercent}% reserve',
                style: const TextStyle(fontSize: 12, color: charcoal),
              ),
            ],
          ),

          const SizedBox(height: 15),

          SizedBox(
            width: double.infinity,
            child: isActive
                ? OutlinedButton(
                    onPressed: _isSaving ? null : _deactivateScenario,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: forestGreen,
                      side: const BorderSide(color: forestGreen),
                    ),
                    child: const Text('Deactivate Scenario'),
                  )
                : ElevatedButton(
                    onPressed: assigned == total && total > 0 && !_isSaving
                        ? () => _activateScenario(scenario)
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: forestGreen,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFFE5E3DA),
                      disabledForegroundColor: charcoal,
                      elevation: 0,
                    ),
                    child: const Text('Activate Scenario'),
                  ),
          ),

          if (!isActive && (assigned != total || total == 0))
            Padding(
              padding: const EdgeInsets.only(top: 9),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, size: 14, color: gold),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      total == 0
                          ? 'Add appliances before activating this scenario.'
                          : 'Assign all appliances before activating.',
                      style: const TextStyle(fontSize: 11, color: charcoal),
                    ),
                  ),
                ],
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

    if (result == null || !mounted) return;

    setState(() => _isSaving = true);

    try {
      final success = await _store.addScenario(result);

      if (!mounted) return;

      _showMessage(
        success
            ? 'Scenario saved successfully.'
            : 'A scenario with this name already exists.',
      );
    } catch (error) {
      if (mounted) _showMessage('Could not save scenario: $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _editScenario(EnergyScenario scenario) async {
    final result = await Navigator.push<EnergyScenario>(
      context,
      MaterialPageRoute(
        builder: (_) => ScenarioEditorScreen(scenario: scenario),
      ),
    );

    if (result == null || !mounted) return;

    setState(() => _isSaving = true);

    try {
      final success = await _store.updateScenario(result);

      if (!mounted) return;

      _showMessage(
        success
            ? 'Scenario updated successfully.'
            : 'Could not update scenario. Check its name.',
      );
    } catch (error) {
      if (mounted) _showMessage('Could not update scenario: $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _activateScenario(EnergyScenario scenario) async {
    setState(() => _isSaving = true);

    try {
      final success = await _store.activateScenario(scenario.id);

      if (!mounted) return;

      _showMessage(
        success
            ? 'Scenario activated successfully.'
            : 'Could not activate this scenario.',
      );
    } catch (error) {
      if (mounted) _showMessage('Activation failed: $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deactivateScenario() async {
    setState(() => _isSaving = true);

    try {
      await _store.deactivateScenario();
    } catch (error) {
      if (mounted) _showMessage('Could not deactivate scenario: $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteScenario(EnergyScenario scenario) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: cardColor,
        title: const Text(
          'Delete Scenario?',
          style: TextStyle(color: forestGreen),
        ),
        content: Text(
          'Delete "${scenario.name}"? This cannot be undone.',
          style: const TextStyle(color: charcoal),
        ),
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

    if (confirmed != true || !mounted) return;

    setState(() => _isSaving = true);

    try {
      final success = await _store.deleteScenario(scenario.id);

      if (!mounted) return;

      _showMessage(
        success
            ? 'Scenario deleted successfully.'
            : 'Could not delete scenario.',
      );
    } catch (error) {
      if (mounted) _showMessage('Could not delete scenario: $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: forestGreen),
    );
  }

  void _showGuide() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ScenarioGuideScreen()),
    );
  }
}

// -----------------------------------------------------------------------------
// SCENARIO GUIDE
// -----------------------------------------------------------------------------

class ScenarioGuideScreen extends StatelessWidget {
  const ScenarioGuideScreen({super.key});

  static const Color forestGreen = Color(0xFF183D32);
  static const Color gold = Color(0xFFB89A58);
  static const Color background = Color(0xFFF6F3EA);
  static const Color cardColor = Color(0xFFFAF8F1);
  static const Color charcoal = Color(0xFF536057);
  static const Color softGreen = Color(0xFFE7EEE7);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'Scenario Guide',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: forestGreen,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: forestGreen,
              borderRadius: BorderRadius.circular(19),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 15),
                Text(
                  'Design Your Energy Strategy',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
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

          const SizedBox(height: 20),

          _guideSection(
            '1. Organize your appliances',
            'Choose how important each appliance is in this scenario.',
            [
              _guideItem(
                Icons.priority_high,
                'Critical',
                'Essential appliances, such as a refrigerator.',
                const Color(0xFFB65B50),
              ),
              _guideItem(
                Icons.remove,
                'Medium',
                'Useful appliances, such as lighting or a television.',
                gold,
              ),
              _guideItem(
                Icons.low_priority,
                'Low',
                'Flexible appliances, such as a washing machine.',
                forestGreen,
              ),
            ],
          ),

          const SizedBox(height: 15),

          _guideSection(
            '2. Understand grid conditions',
            'Set different behavior depending on whether public '
                'electricity is available.',
            [
              _guideItem(
                Icons.electrical_services,
                'Grid available',
                'Choose how each priority group should behave when '
                    'public electricity is available.',
                forestGreen,
              ),
              _guideItem(
                Icons.battery_alert,
                'Grid unavailable',
                'Choose which appliances operate, wait, or stay off '
                    'when public electricity is unavailable.',
                gold,
              ),
            ],
          ),

          const SizedBox(height: 15),

          _guideSection(
            '3. Protect your battery',
            'Set a minimum battery percentage to preserve.',
            [
              _guideItem(
                Icons.battery_charging_full,
                'Battery reserve',
                'For example, a 20% reserve means keeping that '
                    'percentage available as a protection target.',
                forestGreen,
              ),
            ],
          ),

          const SizedBox(height: 15),

          _guideSection(
            '4. Optional weather forecast',
            'Enable weather information if you want future energy '
                'decisions to consider expected solar conditions.',
            [
              _guideItem(
                Icons.cloud_outlined,
                'Weather',
                'Cloud forecasts can help estimate solar availability.',
                gold,
              ),
            ],
          ),

          const SizedBox(height: 15),

          _guideSection(
            'Example ideas',
            'These examples can inspire your own scenarios. '
                'They are not added automatically.',
            [
              _guideItem(
                Icons.home_outlined,
                'Family Evening',
                'Keep essential appliances operating while delaying '
                    'flexible loads.',
                forestGreen,
              ),
              _guideItem(
                Icons.beach_access_outlined,
                'Vacation',
                'Keep only essential appliances operating.',
                gold,
              ),
              _guideItem(
                Icons.battery_saver_outlined,
                'Battery Protection',
                'Preserve battery charge when grid electricity is absent.',
                forestGreen,
              ),
            ],
          ),

          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: const Color(0xFFF2EBD9),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'Important: Your scenarios are saved to your personal '
              'account. Real appliance control through ESP32 will be '
              'connected later. Critical priority does not override '
              'battery, inverter, or electrical safety limits.',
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
        color: cardColor,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE5DDCA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: forestGreen,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            description,
            style: const TextStyle(color: charcoal, height: 1.45, fontSize: 13),
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  static Widget _guideItem(
    IconData icon,
    String title,
    String description,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 37,
            width: 37,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: forestGreen,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: charcoal,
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

// -----------------------------------------------------------------------------
// CREATE / EDIT SCENARIO
// -----------------------------------------------------------------------------

class ScenarioEditorScreen extends StatefulWidget {
  final EnergyScenario? scenario;

  const ScenarioEditorScreen({super.key, this.scenario});

  @override
  State<ScenarioEditorScreen> createState() => _ScenarioEditorScreenState();
}

class _ScenarioEditorScreenState extends State<ScenarioEditorScreen> {
  static const Color forestGreen = Color(0xFF183D32);
  static const Color gold = Color(0xFFB89A58);
  static const Color background = Color(0xFFF6F3EA);
  static const Color cardColor = Color(0xFFFAF8F1);
  static const Color charcoal = Color(0xFF536057);
  static const Color borderColor = Color(0xFFE5DDCA);
  static const Color softGreen = Color(0xFFE7EEE7);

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
      backgroundColor: background,
      appBar: AppBar(
        title: Text(
          widget.scenario == null ? 'Create Scenario' : 'Edit Scenario',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: forestGreen,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
          children: [
            _sectionTitle('1. Scenario details'),
            _card(
              Column(
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: _inputDecoration(
                      'Scenario name',
                      'Example: Family Evening',
                      Icons.edit_outlined,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Enter a scenario name.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 2,
                    decoration: _inputDecoration(
                      'Description',
                      'What is this scenario for?',
                      Icons.notes,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            _sectionTitle('2. Assign appliance priorities'),
            _card(
              _appliances.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'No appliances added yet. Add appliances first '
                        'from the Appliances page.',
                        style: TextStyle(color: charcoal, height: 1.5),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Every appliance must belong to one priority group.',
                          style: TextStyle(fontSize: 12, color: charcoal),
                        ),
                        const SizedBox(height: 14),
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
                  _ruleHeading(
                    'When public grid is available',
                    'Choose what each priority group should do.',
                    forestGreen,
                  ),
                  const SizedBox(height: 10),
                  ...AppliancePriority.values.map(
                    (priority) => _ruleDropdown(priority, _gridAvailable),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(color: borderColor),
                  ),
                  _ruleHeading(
                    'When public grid is unavailable',
                    'Choose which appliances operate, wait, or stay off.',
                    gold,
                  ),
                  const SizedBox(height: 10),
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
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: forestGreen,
                          ),
                        ),
                      ),
                      Text(
                        '$_batteryReserve%',
                        style: const TextStyle(
                          color: forestGreen,
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Set the battery level you want to preserve.',
                    style: TextStyle(fontSize: 12, color: charcoal),
                  ),
                  Slider(
                    value: _batteryReserve.toDouble(),
                    min: 0,
                    max: 100,
                    divisions: 20,
                    activeColor: forestGreen,
                    inactiveColor: borderColor,
                    label: '$_batteryReserve%',
                    onChanged: (value) {
                      setState(() => _batteryReserve = value.round());
                    },
                  ),
                  const Divider(color: borderColor),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _useWeather,
                    activeThumbColor: forestGreen,
                    title: const Text(
                      'Use weather forecast',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: forestGreen,
                      ),
                    ),
                    subtitle: const Text(
                      'Consider expected solar conditions in future decisions.',
                      style: TextStyle(fontSize: 12, color: charcoal),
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
                  backgroundColor: forestGreen,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            const Text(
              'These settings configure the app only. Real hardware '
              'control will be connected later.',
              textAlign: TextAlign.center,
              style: TextStyle(color: charcoal, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, String hint, IconData icon) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: forestGreen, size: 20),
      filled: true,
      fillColor: background,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: forestGreen, width: 1.5),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: forestGreen,
        ),
      ),
    );
  }

  Widget _card(Widget child) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: child,
    );
  }

  Widget _ruleHeading(String title, String subtitle, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: color,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: const TextStyle(fontSize: 11, color: charcoal)),
      ],
    );
  }

  Widget _applianceAssignment(Appliance appliance) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            height: 35,
            width: 35,
            decoration: BoxDecoration(
              color: softGreen,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.electrical_services,
              color: forestGreen,
              size: 19,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appliance.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: forestGreen,
                    fontSize: 13,
                  ),
                ),
                Text(
                  '${appliance.power} W',
                  style: const TextStyle(color: charcoal, fontSize: 11),
                ),
              ],
            ),
          ),
          DropdownButton<AppliancePriority>(
            value: _assignments[appliance.id],
            hint: const Text('Assign', style: TextStyle(fontSize: 12)),
            underline: const SizedBox(),
            borderRadius: BorderRadius.circular(12),
            items: AppliancePriority.values.map((priority) {
              return DropdownMenuItem(
                value: priority,
                child: Text(
                  _priorityName(priority),
                  style: const TextStyle(fontSize: 12),
                ),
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
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _priorityName(priority),
              style: const TextStyle(
                color: forestGreen,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          DropdownButton<ScenarioApplianceAction>(
            value: rules[priority],
            underline: const SizedBox(),
            borderRadius: BorderRadius.circular(12),
            items: ScenarioApplianceAction.values.map((action) {
              return DropdownMenuItem(
                value: action,
                child: Text(
                  _actionName(action),
                  style: const TextStyle(fontSize: 12),
                ),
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
          backgroundColor: forestGreen,
        ),
      );
      return;
    }

    final scenario = EnergyScenario(
      id: widget.scenario?.id ?? const Uuid().v4(),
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
