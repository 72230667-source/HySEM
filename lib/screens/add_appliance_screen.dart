import 'package:flutter/material.dart';

import 'appliance.dart';

class AddApplianceScreen extends StatefulWidget {
  final Appliance? appliance;

  const AddApplianceScreen({super.key, this.appliance});

  @override
  State<AddApplianceScreen> createState() => _AddApplianceScreenState();
}

class _AddApplianceScreenState extends State<AddApplianceScreen> {
  static const Color navy = Color(0xFF17365D);
  static const Color teal = Color(0xFF0D9488);

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _powerController = TextEditingController();

  AppliancePriority _priority = AppliancePriority.medium;
  ApplianceMode _mode = ApplianceMode.recommendation;
  EnergySource _source = EnergySource.any;

  bool get isEditing => widget.appliance != null;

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

  void _saveAppliance() {
    if (!_formKey.currentState!.validate()) return;

    final existingAppliance = widget.appliance;

    final appliance = Appliance(
      id:
          existingAppliance?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      power: int.parse(_powerController.text.trim()),
      priority: _priority,
      status: existingAppliance?.status ?? ApplianceStatus.off,
      mode: _mode,
      preferredSource: _source,
    );

    Navigator.pop(context, appliance);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: navy,
        elevation: 0,
        title: Text(
          isEditing ? 'Edit Appliance' : 'Add Appliance',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEditing
                    ? 'Edit Appliance Information'
                    : 'Appliance Information',
                style: const TextStyle(
                  color: navy,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isEditing
                    ? 'Update your appliance settings.'
                    : 'Add an appliance to your household energy system.',
                style: const TextStyle(color: Colors.blueGrey, fontSize: 14),
              ),
              const SizedBox(height: 25),

              _fieldLabel('Appliance Name'),
              TextFormField(
                controller: _nameController,
                decoration: _inputDecoration(
                  'e.g. Washing Machine',
                  Icons.electrical_services,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter an appliance name.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 22),

              _fieldLabel('Power Consumption'),
              TextFormField(
                controller: _powerController,
                keyboardType: TextInputType.number,
                decoration: _inputDecoration(
                  'e.g. 800',
                  Icons.bolt,
                ).copyWith(suffixText: 'Watts (W)'),
                validator: (value) {
                  final power = int.tryParse(value ?? '');
                  if (power == null || power <= 0) {
                    return 'Enter a valid power value.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 25),

              _fieldLabel('Priority Group'),
              _priorityOption(
                AppliancePriority.critical,
                'Critical',
                'Essential appliances that should remain protected',
              ),
              _priorityOption(
                AppliancePriority.medium,
                'Medium',
                'Normal household appliances',
              ),
              _priorityOption(
                AppliancePriority.low,
                'Low',
                'Flexible appliances that can wait',
              ),

              const SizedBox(height: 25),

              _fieldLabel('Energy Management Mode'),
              const Text(
                'Choose how HySEM should manage this appliance.',
                style: TextStyle(color: Colors.blueGrey, fontSize: 13),
              ),
              const SizedBox(height: 12),

              _modeOption(
                ApplianceMode.manual,
                'Manual',
                'You control the appliance yourself.',
                Icons.touch_app_outlined,
              ),
              _modeOption(
                ApplianceMode.recommendation,
                'Recommendation',
                'HySEM suggests when to operate it. You approve each action.',
                Icons.lightbulb_outline,
              ),
              _modeOption(
                ApplianceMode.automatic,
                'Automatic',
                'HySEM manages eligible operations within your settings.',
                Icons.auto_mode,
              ),

              const SizedBox(height: 25),

              _fieldLabel('Preferred Energy Source'),
              const Text(
                'Choose which energy sources HySEM may prefer or use.',
                style: TextStyle(color: Colors.blueGrey, fontSize: 13),
              ),
              const SizedBox(height: 12),

              _sourceOption(
                EnergySource.any,
                'Any Available Source',
                'Use the most suitable permitted source.',
                Icons.bolt,
              ),
              _sourceOption(
                EnergySource.solar,
                'Solar',
                'Prefer solar energy.',
                Icons.wb_sunny_outlined,
              ),
              _sourceOption(
                EnergySource.battery,
                'Battery',
                'Prefer battery power.',
                Icons.battery_charging_full,
              ),
              _sourceOption(
                EnergySource.grid,
                'Public Grid',
                'Prefer public electricity.',
                Icons.electrical_services,
              ),

              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saveAppliance,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: Text(
                    isEditing ? 'Save Changes' : 'Save Appliance',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Text(
        title,
        style: const TextStyle(
          color: navy,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: teal),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFFE5EAF0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFFE5EAF0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: teal, width: 1.5),
      ),
    );
  }

  Widget _priorityOption(
    AppliancePriority value,
    String title,
    String subtitle,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: _priority == value ? teal : const Color(0xFFE5EAF0),
        ),
      ),
      child: RadioGroup<AppliancePriority>(
        groupValue: _priority,
        onChanged: (newValue) {
          if (newValue != null) {
            setState(() => _priority = newValue);
          }
        },
        child: RadioListTile<AppliancePriority>(
          value: value,
          activeColor: teal,
          title: Text(
            title,
            style: const TextStyle(color: navy, fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            subtitle,
            style: const TextStyle(color: Colors.blueGrey, fontSize: 12),
          ),
        ),
      ),
    );
  }

  Widget _modeOption(
    ApplianceMode value,
    String title,
    String subtitle,
    IconData icon,
  ) {
    final selected = _mode == value;

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: selected ? teal : const Color(0xFFE5EAF0)),
      ),
      child: RadioGroup<ApplianceMode>(
        groupValue: _mode,
        onChanged: (newValue) {
          if (newValue != null) {
            setState(() => _mode = newValue);
          }
        },
        child: RadioListTile<ApplianceMode>(
          value: value,
          activeColor: teal,
          secondary: Icon(icon, color: teal),
          title: Text(
            title,
            style: const TextStyle(color: navy, fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            subtitle,
            style: const TextStyle(color: Colors.blueGrey, fontSize: 12),
          ),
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
    final selected = _source == value;

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: selected ? teal : const Color(0xFFE5EAF0)),
      ),
      child: RadioGroup<EnergySource>(
        groupValue: _source,
        onChanged: (newValue) {
          if (newValue != null) {
            setState(() => _source = newValue);
          }
        },
        child: RadioListTile<EnergySource>(
          value: value,
          activeColor: teal,
          secondary: Icon(icon, color: teal),
          title: Text(
            title,
            style: const TextStyle(color: navy, fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            subtitle,
            style: const TextStyle(color: Colors.blueGrey, fontSize: 12),
          ),
        ),
      ),
    );
  }
}
