import 'package:flutter/material.dart';

import 'appliance.dart';
import 'appliance_store.dart';

class AddApplianceScreen extends StatefulWidget {
  final Appliance? appliance;

  const AddApplianceScreen({super.key, this.appliance});

  @override
  State<AddApplianceScreen> createState() => _AddApplianceScreenState();
}

class _AddApplianceScreenState extends State<AddApplianceScreen> {
  static const Color forestGreen = Color(0xFF183D32);
  static const Color gold = Color(0xFFB89A58);
  static const Color cream = Color(0xFFF2EBDD);
  static const Color charcoal = Color(0xFF536057);
  static const Color cardColor = Color(0xFFFAF8F1);
  static const Color borderColor = Color(0xFFE5DDCA);
  static const Color softGreen = Color(0xFFE7EEE7);
  static const Color softGold = Color(0xFFF2EBD9);

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _powerController = TextEditingController();

  AppliancePriority _priority = AppliancePriority.medium;
  ApplianceMode _mode = ApplianceMode.recommendation;
  EnergySource _source = EnergySource.any;

  bool get isEditing => widget.appliance != null;

  int? get _enteredPower => int.tryParse(_powerController.text.trim());

  @override
  void initState() {
    super.initState();

    final appliance = widget.appliance;

    if (appliance != null) {
      _nameController.text = appliance.name;
      _powerController.text = appliance.power.toString();
      _priority = appliance.priority;
      _mode = appliance.mode;
      _source = appliance.preferredSource;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _powerController.dispose();
    super.dispose();
  }

  void _chooseName(String name) {
    setState(() {
      _nameController.text = name;
      _nameController.selection = TextSelection.collapsed(offset: name.length);
    });
  }

  void _openGuide() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ApplianceGuideScreen()),
    );
  }

  // DUPLICATE CHECK

  Future<bool> _confirmDuplicate(String name) async {
    final normalizedName = name.trim().toLowerCase();

    final duplicates = ApplianceStore.instance.appliances.where((a) {
      final sameName = a.name.trim().toLowerCase() == normalizedName;
      final isDifferentAppliance = a.id != widget.appliance?.id;
      return sameName && isDifferentAppliance;
    }).length;

    if (duplicates == 0) return true;
    if (!mounted) return false;

    final message = duplicates == 1
        ? 'You already have a $name in your appliance list.'
        : 'You already have $duplicates appliances named $name.';

    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: cardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text(
              'Appliance already exists',
              style: TextStyle(
                color: forestGreen,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            content: Text(
              '$message\n\nDo you want to add another one?',
              style: const TextStyle(
                color: charcoal,
                height: 1.5,
                fontSize: 14,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel', style: TextStyle(color: charcoal)),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: forestGreen,
                  foregroundColor: Colors.white,
                  elevation: 0,
                ),
                child: const Text('Add Another'),
              ),
            ],
          ),
        ) ??
        false;
  }

  // SAVE APPLIANCE

  Future<void> _saveAppliance() async {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final confirmed = await _confirmDuplicate(name);

    if (!mounted || !confirmed) return;

    final oldAppliance = widget.appliance;

    final appliance = Appliance(
      id: oldAppliance?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      power: int.parse(_powerController.text.trim()),
      priority: _priority,
      status: oldAppliance?.status ?? ApplianceStatus.off,
      mode: _mode,
      preferredSource: _source,
      highPowerSetting: HighPowerSetting.automatic,
    );

    Navigator.pop(context, appliance);
  }

  // POWER CLASSIFICATION

  Widget _powerClassification() {
    final power = _enteredPower;

    if (power == null || power <= 0) {
      return const SizedBox.shrink();
    }

    final isHighPower = power >= Appliance.highPowerThreshold;

    final title = isHighPower ? 'High Power' : 'Normal Power';

    final description = isHighPower
        ? 'This appliance has a power rating of 1,000 W or above.'
        : 'This appliance has a power rating below 1,000 W.';

    return Container(
      margin: const EdgeInsets.only(top: 11),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isHighPower ? softGold : softGreen,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            isHighPower ? Icons.bolt : Icons.check_circle_outline,
            color: isHighPower ? gold : forestGreen,
            size: 22,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: isHighPower ? gold : forestGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    color: charcoal,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const Text(
            'AUTO',
            style: TextStyle(
              color: charcoal,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // MAIN SCREEN

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        backgroundColor: cream,
        foregroundColor: forestGreen,
        elevation: 0,
        title: Text(
          isEditing ? 'Edit Appliance' : 'Add Appliance',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
        ),
        actions: [
          IconButton(
            onPressed: _openGuide,
            tooltip: 'Appliance Guide',
            icon: const Icon(Icons.help_outline),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
          children: [
            Text(
              isEditing ? 'Update your appliance' : 'Set up your appliance',
              style: const TextStyle(
                color: forestGreen,
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 7),
            const Text(
              'Add a few details to include this appliance in your energy plan.',
              style: TextStyle(color: charcoal, fontSize: 13, height: 1.5),
            ),
            const SizedBox(height: 25),

            _sectionTitle('Appliance Name'),
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: _inputDecoration(
                'e.g. Refrigerator',
                Icons.electrical_services_outlined,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter an appliance name.';
                }
                if (value.trim().length < 2) {
                  return 'Enter at least 2 characters.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),

            const Text(
              'Quick selection',
              style: TextStyle(
                color: charcoal,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 9),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  [
                    'Refrigerator',
                    'Lighting',
                    'Television',
                    'Washing Machine',
                    'Air Conditioner',
                    'Other',
                  ].map((name) {
                    final selected = _nameController.text == name;

                    return ActionChip(
                      label: Text(name),
                      onPressed: () {
                        if (name == 'Other') {
                          setState(() => _nameController.clear());
                        } else {
                          _chooseName(name);
                        }
                      },
                      backgroundColor: selected ? softGreen : cardColor,
                      side: BorderSide(
                        color: selected ? forestGreen : borderColor,
                      ),
                      labelStyle: TextStyle(
                        color: forestGreen,
                        fontSize: 12,
                        fontWeight: selected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    );
                  }).toList(),
            ),

            const SizedBox(height: 27),

            _sectionTitle('Power Consumption'),
            TextFormField(
              controller: _powerController,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: _inputDecoration(
                'Enter power consumption',
                Icons.bolt,
              ).copyWith(suffixText: 'W'),
              validator: (value) {
                final power = int.tryParse(value?.trim() ?? '');
                if (power == null || power <= 0) {
                  return 'Enter a valid number greater than 0.';
                }
                return null;
              },
            ),

            _powerClassification(),

            const SizedBox(height: 12),
            _infoBox(
              'HySEM automatically classifies power consumption '
              'based on the wattage you enter.',
            ),

            const SizedBox(height: 27),

            _sectionTitle('How important is this appliance?'),
            const Text(
              'Choose its priority in your household.',
              style: TextStyle(color: charcoal, fontSize: 12),
            ),
            const SizedBox(height: 11),

            _priorityOption(
              AppliancePriority.critical,
              'Critical',
              'Essential appliances, such as a refrigerator.',
              Icons.priority_high,
            ),
            _priorityOption(
              AppliancePriority.medium,
              'Medium',
              'Normal household appliances.',
              Icons.remove,
            ),
            _priorityOption(
              AppliancePriority.low,
              'Low',
              'Can wait when energy is limited.',
              Icons.keyboard_arrow_down,
            ),

            const SizedBox(height: 27),

            _sectionTitle('Preferred Energy Source'),
            const Text(
              'Which source should HySEM prefer?',
              style: TextStyle(color: charcoal, fontSize: 12),
            ),
            const SizedBox(height: 11),

            _sourceOption(
              EnergySource.any,
              'Any Available',
              'Let HySEM choose a suitable source.',
              Icons.bolt,
            ),
            _sourceOption(
              EnergySource.solar,
              'Solar',
              'Prefer solar when available.',
              Icons.wb_sunny_outlined,
            ),
            _sourceOption(
              EnergySource.battery,
              'Battery',
              'Prefer battery when permitted.',
              Icons.battery_charging_full,
            ),
            _sourceOption(
              EnergySource.grid,
              'Public Grid',
              'Prefer grid electricity when available.',
              Icons.electrical_services_outlined,
            ),

            const SizedBox(height: 27),
            _advancedSettings(),
            const SizedBox(height: 28),

            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: _saveAppliance,
                style: ElevatedButton.styleFrom(
                  backgroundColor: forestGreen,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                child: Text(
                  isEditing ? 'Save Changes' : 'Add Appliance',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 13),
            const Center(
              child: Text(
                'You can change these settings later.',
                style: TextStyle(color: charcoal, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ADVANCED SETTINGS

  Widget _advancedSettings() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.tune, color: forestGreen),
              SizedBox(width: 9),
              Text(
                'Advanced Settings',
                style: TextStyle(
                  color: forestGreen,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          const Text(
            'Optional settings for managing this appliance.',
            style: TextStyle(color: charcoal, fontSize: 12),
          ),
          const SizedBox(height: 18),

          _sectionTitle('Management Mode'),
          _modeOption(
            ApplianceMode.manual,
            'Manual',
            'You control the appliance.',
            Icons.touch_app_outlined,
          ),
          _modeOption(
            ApplianceMode.recommendation,
            'Recommendation',
            'HySEM suggests; you approve.',
            Icons.lightbulb_outline,
          ),
          _modeOption(
            ApplianceMode.automatic,
            'Automatic',
            'Intended for future hardware-based control.',
            Icons.auto_mode,
          ),

          const SizedBox(height: 9),
          _infoBox(
            'Automatic hardware control requires ESP32 integration '
            'and compatible hardware. It is not active yet.',
          ),
        ],
      ),
    );
  }

  // FORM HELPERS

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          color: forestGreen,
          fontSize: 15,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: charcoal, fontSize: 13),
      prefixIcon: Icon(icon, color: forestGreen),
      filled: true,
      fillColor: cardColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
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
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
    );
  }

  Widget _priorityOption(
    AppliancePriority value,
    String title,
    String subtitle,
    IconData icon,
  ) {
    return _choiceCard(
      selected: _priority == value,
      child: RadioGroup<AppliancePriority>(
        groupValue: _priority,
        onChanged: (newValue) {
          if (newValue != null) {
            setState(() => _priority = newValue);
          }
        },
        child: RadioListTile<AppliancePriority>(
          value: value,
          activeColor: forestGreen,
          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
          visualDensity: VisualDensity.compact,
          secondary: Icon(icon, color: forestGreen),
          title: _choiceTitle(title),
          subtitle: _choiceSubtitle(subtitle),
        ),
      ),
    );
  }

  Widget _sourceOption(
    EnergySource value,
    String title,
    String subtitle,
    IconData icon,
  ) {
    return _choiceCard(
      selected: _source == value,
      child: RadioGroup<EnergySource>(
        groupValue: _source,
        onChanged: (newValue) {
          if (newValue != null) {
            setState(() => _source = newValue);
          }
        },
        child: RadioListTile<EnergySource>(
          value: value,
          activeColor: forestGreen,
          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
          visualDensity: VisualDensity.compact,
          secondary: Icon(icon, color: forestGreen),
          title: _choiceTitle(title),
          subtitle: _choiceSubtitle(subtitle),
        ),
      ),
    );
  }

  // MANAGEMENT MODE OPTIONS WITH EXTRA SPACING

  Widget _modeOption(
    ApplianceMode value,
    String title,
    String subtitle,
    IconData icon,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: _choiceCard(
        selected: _mode == value,
        child: RadioGroup<ApplianceMode>(
          groupValue: _mode,
          onChanged: (newValue) {
            if (newValue != null) {
              setState(() => _mode = newValue);
            }
          },
          child: RadioListTile<ApplianceMode>(
            value: value,
            activeColor: forestGreen,
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            visualDensity: VisualDensity.compact,
            secondary: Icon(icon, color: forestGreen),
            title: _choiceTitle(title),
            subtitle: _choiceSubtitle(subtitle),
          ),
        ),
      ),
    );
  }

  Widget _choiceCard({required bool selected, required Widget child}) {
    return Material(
      color: selected ? softGreen : cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? forestGreen : borderColor,
          width: selected ? 1.3 : 1,
        ),
      ),
      child: child,
    );
  }

  Widget _choiceTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: forestGreen,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _choiceSubtitle(String subtitle) {
    return Text(
      subtitle,
      style: const TextStyle(color: charcoal, fontSize: 12, height: 1.35),
    );
  }

  Widget _infoBox(String message) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: softGreen,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: forestGreen, size: 18),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: forestGreen,
                fontSize: 12,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// APPLIANCE GUIDE

class ApplianceGuideScreen extends StatelessWidget {
  const ApplianceGuideScreen({super.key});

  static const Color forestGreen = Color(0xFF183D32);
  static const Color cream = Color(0xFFF2EBDD);
  static const Color charcoal = Color(0xFF536057);
  static const Color cardColor = Color(0xFFFAF8F1);
  static const Color borderColor = Color(0xFFE5DDCA);
  static const Color gold = Color(0xFFB89A58);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        backgroundColor: cream,
        foregroundColor: forestGreen,
        elevation: 0,
        title: const Text(
          'Appliance Guide',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 22, 18, 30),
        children: [
          const Text(
            'Adding an appliance',
            style: TextStyle(
              color: forestGreen,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Use this guide to understand the information HySEM needs '
            'to manage your household energy.',
            style: TextStyle(color: charcoal, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 24),

          _guideSection(
            number: '01',
            title: 'Appliance Name',
            description:
                'Enter the name of the appliance you want to register. '
                'You can select a suggested name or type your own.',
            exampleTitle: 'Examples',
            examples: [
              'Refrigerator',
              'Television',
              'Washing Machine',
              'Air Conditioner',
            ],
          ),

          _guideSection(
            number: '02',
            title: 'Power Consumption',
            description:
                'Power consumption indicates how much electrical power '
                'an appliance uses while operating. It is measured in watts (W).',
            exampleTitle: 'Where can I find it?',
            examples: [
              'Check the rating label on the appliance.',
              'Look in the product manual or specifications.',
              'Use the rated power in watts, not the electricity bill.',
            ],
            note:
                'For example, an appliance rated at 800 W uses 800 watts '
                'of power while operating at its rated level.',
          ),

          _guideSection(
            number: '03',
            title: 'Power Classification',
            description:
                'HySEM calculates this classification automatically '
                'using the power value you enter. You do not need to select it.',
            exampleTitle: 'Classification rule',
            examples: [
              'Below 1,000 W: Normal Power',
              '1,000 W or above: High Power',
            ],
          ),

          _guideSection(
            number: '04',
            title: 'Priority',
            description:
                'Priority tells an energy scenario which appliances '
                'should receive attention first when available energy is limited.',
            exampleTitle: 'Choose the appropriate level',
            examples: [
              'Critical: essential appliances, such as a refrigerator.',
              'Medium: regular household appliances, such as a television.',
              'Low: flexible appliances, such as a washing machine.',
            ],
            note:
                'Priority helps organize energy decisions. It does not '
                'override electrical or battery safety limits.',
          ),

          _guideSection(
            number: '05',
            title: 'Preferred Energy Source',
            description:
                'Choose the energy source you would like HySEM to prefer. '
                'The actual source still depends on availability and system rules.',
            exampleTitle: 'Available choices',
            examples: [
              'Any Available: HySEM chooses a suitable permitted source.',
              'Solar: prefer energy generated by solar panels.',
              'Battery: prefer stored battery energy when permitted.',
              'Public Grid: prefer grid electricity when available.',
            ],
            note:
                'A preferred source is not a guarantee. HySEM must consider '
                'whether the source is available and safe to use.',
          ),

          _guideSection(
            number: '06',
            title: 'Management Mode',
            description:
                'This setting determines how you want the appliance '
                'to be managed.',
            exampleTitle: 'Available modes',
            examples: [
              'Manual: you decide when the appliance operates.',
              'Recommendation: HySEM suggests an action and you approve it.',
              'Automatic: intended for automatic control through compatible hardware.',
            ],
            note:
                'Automatic hardware control is not active yet. It will '
                'require ESP32 integration and compatible electrical hardware.',
          ),

          const SizedBox(height: 10),
          Divider(color: borderColor),
          const SizedBox(height: 13),

          const Text(
            'Before adding your appliance',
            style: TextStyle(
              color: forestGreen,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Make sure the appliance name and wattage are correct. '
            'You can edit its settings later from your appliance list.',
            style: TextStyle(color: charcoal, fontSize: 13, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _guideSection({
    required String number,
    required String title,
    required String description,
    required String exampleTitle,
    required List<String> examples,
    String? note,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 15),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                number,
                style: const TextStyle(
                  color: gold,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: forestGreen,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: const TextStyle(color: charcoal, fontSize: 13, height: 1.55),
          ),
          const SizedBox(height: 14),
          Text(
            exampleTitle,
            style: const TextStyle(
              color: forestGreen,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 9),
          ...examples.map(
            (example) => Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Icon(Icons.circle, size: 5, color: gold),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      example,
                      style: const TextStyle(
                        color: forestGreen,
                        fontSize: 12,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (note != null) ...[
            const SizedBox(height: 8),
            Text(
              note,
              style: const TextStyle(
                color: charcoal,
                fontSize: 12,
                height: 1.5,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
