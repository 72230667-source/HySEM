import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'welcome_screen.dart';
import 'notification_store.dart';

const Color forestGreen = Color(0xFF183D32);
const Color mutedGold = Color(0xFFB89A58);
const Color creamBackground = Color(0xFFF6F3EA);
const Color cardColor = Color(0xFFFAF8F1);
const Color charcoal = Color(0xFF536057);
const Color beigeBorder = Color(0xFFE5DDCA);
const Color softGreen = Color(0xFFE7EEE7);
const Color softGold = Color(0xFFF2EBD9);

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const String _batteryReserveKey = 'battery_reserve';

  final SupabaseClient supabase = Supabase.instance.client;

  double batteryWarning = 30;
  double batteryReserve = 20;

  static const List<String> _batteryTypes = [
    'Lead-Acid',
    'AGM',
    'Gel',
    'LiFePO4',
    'Other',
  ];

  String? batteryType;

  final TextEditingController batteryCapacityController =
      TextEditingController();

  final TextEditingController batteryRatedVoltageController =
      TextEditingController();

  final TextEditingController batteryMinVoltageController =
      TextEditingController();

  final TextEditingController batteryMaxVoltageController =
      TextEditingController();

  // Grid configuration
  final TextEditingController gridCapacityController = TextEditingController(
    text: '2200',
  );

  bool lowBatteryNotifications = true;
  bool energyNotifications = true;
  bool deviceNotifications = true;

  bool isLoading = true;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    batteryCapacityController.dispose();
    batteryRatedVoltageController.dispose();
    batteryMinVoltageController.dispose();
    batteryMaxVoltageController.dispose();
    gridCapacityController.dispose();
    super.dispose();
  }

  // LOAD SETTINGS FROM SUPABASE

  Future<void> _loadSettings() async {
    final user = supabase.auth.currentUser;

    if (user == null) {
      if (mounted) setState(() => isLoading = false);
      return;
    }

    try {
      final data = await supabase
          .from('user_settings')
          .select()
          .eq('user_id', user.id)
          .maybeSingle();

      if (data == null) {
        await supabase.from('user_settings').insert({
          'user_id': user.id,
          'max_grid_capacity_w': 2200,
        });
      } else {
        if (!mounted) return;

        setState(() {
          batteryWarning = (data['battery_warning'] as num?)?.toDouble() ?? 30;

          batteryReserve = (data['battery_reserve'] as num?)?.toDouble() ?? 20;

          lowBatteryNotifications =
              data['low_battery_notifications'] as bool? ?? true;

          energyNotifications = data['energy_notifications'] as bool? ?? true;

          deviceNotifications = data['device_notifications'] as bool? ?? true;

          final savedBatteryType = data['battery_type'] as String?;

          batteryType = _batteryTypes.contains(savedBatteryType)
              ? savedBatteryType
              : null;

          batteryCapacityController.text = _numberToText(
            data['battery_capacity_ah'],
          );

          batteryRatedVoltageController.text = _numberToText(
            data['battery_rated_voltage'],
          );

          batteryMinVoltageController.text = _numberToText(
            data['battery_min_voltage'],
          );

          batteryMaxVoltageController.text = _numberToText(
            data['battery_max_voltage'],
          );

          gridCapacityController.text = _numberToText(
            data['max_grid_capacity_w'] ?? 2200,
          );
        });
      }

      // Synchronize the saved battery reserve.
      final preferences = await SharedPreferences.getInstance();

      await preferences.setDouble(_batteryReserveKey, batteryReserve);
    } catch (error) {
      debugPrint('Could not load settings: $error');

      if (mounted) {
        _showMessage('Could not load settings from Supabase.');
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  // SAVE ALL SETTINGS TO SUPABASE

  Future<void> _saveSettings() async {
    final user = supabase.auth.currentUser;

    if (user == null) return;

    try {
      if (mounted) setState(() => isSaving = true);

      await supabase.from('user_settings').upsert({
        'user_id': user.id,
        'battery_warning': batteryWarning,
        'battery_reserve': batteryReserve,
        'low_battery_notifications': lowBatteryNotifications,
        'energy_notifications': energyNotifications,
        'device_notifications': deviceNotifications,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id');

      final preferences = await SharedPreferences.getInstance();

      await preferences.setDouble(_batteryReserveKey, batteryReserve);
    } catch (error) {
      debugPrint('Could not save settings: $error');

      if (mounted) {
        _showMessage('Could not save settings. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  String _numberToText(dynamic value) {
    if (value == null) return '';

    if (value is num) {
      return value.toString();
    }

    return '';
  }

  double? _readNumber(TextEditingController controller) {
    final value = controller.text.trim();

    if (value.isEmpty) return null;

    return double.tryParse(value);
  }

  // SAVE BATTERY CONFIGURATION

  Future<void> _saveBatteryConfiguration() async {
    final user = supabase.auth.currentUser;

    if (user == null) return;

    final capacity = _readNumber(batteryCapacityController);
    final ratedVoltage = _readNumber(batteryRatedVoltageController);
    final minVoltage = _readNumber(batteryMinVoltageController);
    final maxVoltage = _readNumber(batteryMaxVoltageController);

    if (batteryType == null ||
        capacity == null ||
        ratedVoltage == null ||
        minVoltage == null ||
        maxVoltage == null) {
      _showMessage('Please complete all battery configuration fields.');
      return;
    }

    if (capacity <= 0 ||
        ratedVoltage <= 0 ||
        minVoltage <= 0 ||
        maxVoltage <= 0 ||
        maxVoltage <= minVoltage) {
      _showMessage(
        'Enter positive values and make sure maximum voltage is higher than minimum voltage.',
      );
      return;
    }

    try {
      setState(() => isSaving = true);

      await supabase.from('user_settings').upsert({
        'user_id': user.id,
        'battery_type': batteryType,
        'battery_capacity_ah': capacity,
        'battery_rated_voltage': ratedVoltage,
        'battery_min_voltage': minVoltage,
        'battery_max_voltage': maxVoltage,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id');

      if (mounted) {
        _showMessage('Battery configuration saved successfully.');
      }
    } catch (error) {
      debugPrint('Could not save battery configuration: $error');

      if (mounted) {
        _showMessage('Could not save battery configuration. Please try again.');
      }
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  // SAVE GRID CONFIGURATION

  Future<void> _saveGridConfiguration() async {
    final user = supabase.auth.currentUser;

    if (user == null) return;

    final capacity = _readNumber(gridCapacityController);

    if (capacity == null || capacity <= 0) {
      _showMessage('Enter a valid maximum grid capacity.');
      return;
    }

    try {
      setState(() => isSaving = true);

      await supabase.from('user_settings').upsert({
        'user_id': user.id,
        'max_grid_capacity_w': capacity,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id');

      if (mounted) {
        _showMessage('Grid configuration saved successfully.');
      }
    } catch (error) {
      debugPrint('Could not save grid configuration: $error');

      if (mounted) {
        _showMessage('Could not save grid configuration. Please try again.');
      }
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: forestGreen),
    );
  }

  String get userEmail {
    return supabase.auth.currentUser?.email ?? 'No email available';
  }

  String get userName {
    final metadata = supabase.auth.currentUser?.userMetadata;

    return metadata?['full_name'] ?? metadata?['name'] ?? 'HySEM User';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: creamBackground,
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator(color: forestGreen))
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
                children: [
                  const Text(
                    'Settings',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: forestGreen,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Manage your energy preferences and account.',
                    style: TextStyle(fontSize: 14, color: charcoal),
                  ),

                  const SizedBox(height: 28),

                  // BATTERY CONFIGURATION
                  _sectionTitle(
                    'Battery Configuration',
                    Icons.battery_std_rounded,
                  ),
                  const SizedBox(height: 12),

                  _settingsCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Enter the specifications of your actual battery.',
                          style: TextStyle(
                            fontSize: 13,
                            color: charcoal,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 16),

                        _batteryTypeDropdown(),

                        const SizedBox(height: 14),

                        _batteryInput(
                          controller: batteryCapacityController,
                          label: 'Battery Capacity',
                          suffix: 'Ah',
                          hint: 'e.g. 100',
                        ),

                        const SizedBox(height: 14),

                        _batteryInput(
                          controller: batteryRatedVoltageController,
                          label: 'Rated Battery Voltage',
                          suffix: 'V',
                          hint: 'e.g. 12, 24 or 48',
                        ),

                        const SizedBox(height: 14),

                        Row(
                          children: [
                            Expanded(
                              child: _batteryInput(
                                controller: batteryMinVoltageController,
                                label: 'Minimum Voltage',
                                suffix: 'V',
                                hint: 'e.g. 10.5',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _batteryInput(
                                controller: batteryMaxVoltageController,
                                label: 'Maximum Voltage',
                                suffix: 'V',
                                hint: 'e.g. 14.4',
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: softGold,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: mutedGold,
                                size: 20,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Use the voltage limits specified by your battery manufacturer. These values are used to estimate the battery percentage.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: charcoal,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: isSaving
                                ? null
                                : _saveBatteryConfiguration,
                            icon: const Icon(Icons.save_outlined),
                            label: const Text('Save Battery Configuration'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: forestGreen,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // GRID CONFIGURATION
                  _sectionTitle(
                    'Grid Configuration',
                    Icons.electrical_services_rounded,
                  ),
                  const SizedBox(height: 12),

                  _settingsCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Configure the maximum available public grid capacity.',
                          style: TextStyle(
                            fontSize: 13,
                            color: charcoal,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 16),

                        _batteryInput(
                          controller: gridCapacityController,
                          label: 'Maximum Grid Capacity',
                          suffix: 'W',
                          hint: 'e.g. 2200',
                        ),

                        const SizedBox(height: 12),

                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: softGold,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: mutedGold,
                                size: 20,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'The initial 2200 W value is provisional, based on the prototype 10 A RCBO and an assumed 220 V supply. Verify the ratings of the relay, plug, wiring and other components before operation.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: charcoal,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: isSaving ? null : _saveGridConfiguration,
                            icon: const Icon(Icons.save_outlined),
                            label: const Text('Save Grid Configuration'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: forestGreen,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // BATTERY SETTINGS
                  _sectionTitle(
                    'Battery Settings',
                    Icons.battery_charging_full_outlined,
                  ),
                  const SizedBox(height: 12),

                  _settingsCard(
                    child: Column(
                      children: [
                        _sliderSetting(
                          title: 'Low Battery Warning',
                          description:
                              'Receive a warning when battery level drops below this value.',
                          value: batteryWarning,
                          min: 10,
                          max: 60,
                          suffix: '%',
                          onChanged: (value) {
                            setState(() {
                              batteryWarning = value;
                            });
                          },
                          onChangeEnd: (_) => _saveSettings(),
                        ),

                        const Divider(height: 30, color: beigeBorder),

                        _sliderSetting(
                          title: 'Battery Reserve',
                          description:
                              'Keep this percentage available as a backup reserve.',
                          value: batteryReserve,
                          min: 10,
                          max: 50,
                          suffix: '%',
                          onChanged: (value) {
                            setState(() {
                              batteryReserve = value;
                            });
                          },
                          onChangeEnd: (_) => _saveSettings(),
                        ),

                        const SizedBox(height: 12),

                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: softGold,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: mutedGold,
                                size: 20,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'These are application preferences. Actual battery safety limits always take priority.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: charcoal,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // NOTIFICATIONS
                  _sectionTitle(
                    'Notifications',
                    Icons.notifications_none_rounded,
                  ),
                  const SizedBox(height: 12),

                  _settingsCard(
                    child: Column(
                      children: [
                        _switchSetting(
                          title: 'Low Battery Alerts',
                          description:
                              'Get notified when battery level is low.',
                          value: lowBatteryNotifications,
                          onChanged: (value) {
                            setState(() {
                              lowBatteryNotifications = value;
                            });
                            _saveSettings();
                          },
                        ),

                        const Divider(height: 24, color: beigeBorder),

                        _switchSetting(
                          title: 'Energy Updates',
                          description: 'Receive updates about energy usage.',
                          value: energyNotifications,
                          onChanged: (value) {
                            setState(() {
                              energyNotifications = value;
                            });
                            _saveSettings();
                          },
                        ),

                        const Divider(height: 24, color: beigeBorder),

                        _switchSetting(
                          title: 'Device Alerts',
                          description:
                              'Get notified about device connection status.',
                          value: deviceNotifications,
                          onChanged: (value) {
                            setState(() {
                              deviceNotifications = value;
                            });
                            _saveSettings();
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // DEVICE CONNECTION
                  _sectionTitle(
                    'Device Connection',
                    Icons.devices_other_rounded,
                  ),
                  const SizedBox(height: 12),

                  _settingsCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: softGreen,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.memory_rounded,
                                color: forestGreen,
                                size: 25,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'ESP32 Controller',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: forestGreen,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Not connected',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: charcoal,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: softGold,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Offline',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: mutedGold,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        const Text(
                          'Device configuration will be available after ESP32 integration.',
                          style: TextStyle(
                            fontSize: 13,
                            color: charcoal,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ACCOUNT
                  _sectionTitle('Account', Icons.person_outline_rounded),
                  const SizedBox(height: 12),

                  _settingsCard(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: softGreen,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(
                                Icons.person_rounded,
                                color: forestGreen,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    userName,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: forestGreen,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'HySEM Account',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: charcoal,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const Divider(height: 28, color: beigeBorder),

                        _accountInfo(
                          icon: Icons.email_outlined,
                          label: 'Email Address',
                          value: userEmail,
                        ),

                        const SizedBox(height: 22),

                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _confirmLogout,
                            icon: const Icon(Icons.logout_rounded),
                            label: const Text('Log Out'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                              side: BorderSide(color: Colors.red.shade200),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  Center(
                    child: Column(
                      children: [
                        if (isSaving)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 8),
                            child: Text(
                              'Saving settings...',
                              style: TextStyle(fontSize: 12, color: charcoal),
                            ),
                          ),
                        const Text(
                          'HySEM • Smart Energy Management',
                          style: TextStyle(
                            fontSize: 12,
                            color: charcoal,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  // BATTERY TYPE DROPDOWN

  Widget _batteryTypeDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Battery Type',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: forestGreen,
          ),
        ),
        const SizedBox(height: 7),

        DropdownButtonFormField<String>(
          initialValue: batteryType,
          isExpanded: true,
          decoration: InputDecoration(
            hintText: 'Select battery type',
            filled: true,
            fillColor: creamBackground,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 13,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: beigeBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: beigeBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: forestGreen, width: 1.4),
            ),
          ),
          items: _batteryTypes
              .map(
                (type) =>
                    DropdownMenuItem<String>(value: type, child: Text(type)),
              )
              .toList(),
          onChanged: (value) {
            setState(() => batteryType = value);
          },
        ),
      ],
    );
  }

  // NUMERIC INPUT FIELD

  Widget _batteryInput({
    required TextEditingController controller,
    required String label,
    required String suffix,
    required String hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: forestGreen,
          ),
        ),
        const SizedBox(height: 7),

        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
          ],
          decoration: InputDecoration(
            hintText: hint,
            suffixText: suffix,
            filled: true,
            fillColor: creamBackground,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 13,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: beigeBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: beigeBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: forestGreen, width: 1.4),
            ),
          ),
        ),
      ],
    );
  }

  // SECTION TITLE

  Widget _sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: forestGreen, size: 21),
        const SizedBox(width: 9),
        Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: forestGreen,
          ),
        ),
      ],
    );
  }

  // SETTINGS CARD

  Widget _settingsCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: beigeBorder),
      ),
      child: child,
    );
  }

  // SLIDER SETTING

  Widget _sliderSetting({
    required String title,
    required String description,
    required double value,
    required double min,
    required double max,
    required String suffix,
    required ValueChanged<double> onChanged,
    required ValueChanged<double> onChangeEnd,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: forestGreen,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '${value.round()}$suffix',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: mutedGold,
              ),
            ),
          ],
        ),

        const SizedBox(height: 6),

        Text(
          description,
          style: const TextStyle(fontSize: 12, color: charcoal, height: 1.4),
        ),

        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: forestGreen,
            inactiveTrackColor: beigeBorder,
            thumbColor: mutedGold,
            overlayColor: mutedGold.withValues(alpha: 0.12),
            trackHeight: 4,
          ),
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: ((max - min) / 5).round(),
            onChanged: onChanged,
            onChangeEnd: onChangeEnd,
          ),
        ),
      ],
    );
  }

  // SWITCH SETTING

  Widget _switchSetting({
    required String title,
    required String description,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: forestGreen,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 12,
                  color: charcoal,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(width: 8),

        Switch(
          value: value,
          activeThumbColor: forestGreen,
          activeTrackColor: softGreen,
          inactiveThumbColor: Colors.white,
          inactiveTrackColor: beigeBorder,
          onChanged: onChanged,
        ),
      ],
    );
  }

  // ACCOUNT INFORMATION

  Widget _accountInfo({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(width: 2),
        Icon(icon, color: mutedGold, size: 21),
        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: charcoal),
              ),
              const SizedBox(height: 5),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: forestGreen,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // LOGOUT

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Log Out',
            style: TextStyle(color: forestGreen, fontWeight: FontWeight.bold),
          ),
          content: const Text(
            'Are you sure you want to log out of your account?',
            style: TextStyle(color: charcoal, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel', style: TextStyle(color: charcoal)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: forestGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Log Out'),
            ),
          ],
        );
      },
    );

    if (shouldLogout != true || !mounted) return;

    try {
      await supabase.auth.signOut();

      NotificationStore.instance.clearForLogout();

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const WelcomeScreen()),
        (route) => false,
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Logout failed: $error'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }
}
