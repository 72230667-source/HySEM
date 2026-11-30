import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'welcome_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const Color navy = Color(0xFF17365D);
  static const Color teal = Color(0xFF0D9488);
  static const Color background = Color(0xFFF7F9FC);
  static const Color muted = Color(0xFF64748B);

  double batteryWarning = 30;
  double batteryReserve = 20;

  bool lowBatteryNotifications = true;
  bool energyNotifications = true;
  bool deviceNotifications = true;

  final SupabaseClient supabase = Supabase.instance.client;

  User? get currentUser => supabase.auth.currentUser;

  String get userEmail => currentUser?.email ?? 'No email available';

  String get userName {
    final metadata = currentUser?.userMetadata;

    return metadata?['full_name'] ?? metadata?['name'] ?? 'HySEM User';
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        color: background,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Settings',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Manage your account and system preferences.',
                style: TextStyle(fontSize: 14, color: muted),
              ),
              const SizedBox(height: 25),

              // BATTERY SETTINGS
              _sectionTitle('Battery Settings'),
              _settingsCard(
                children: [
                  _sliderSetting(
                    title: 'Low Battery Warning',
                    description:
                        'Get notified when battery charge falls below this level.',
                    value: batteryWarning,
                    onChanged: (value) {
                      setState(() => batteryWarning = value);
                    },
                    min: 10,
                    max: 60,
                  ),
                  const Divider(height: 28),
                  _sliderSetting(
                    title: 'Battery Reserve',
                    description: 'Preferred minimum battery level to preserve.',
                    value: batteryReserve,
                    onChanged: (value) {
                      setState(() => batteryReserve = value);
                    },
                    min: 10,
                    max: 50,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'These values are user preferences. Actual battery '
                    'protection must follow the battery and inverter safety limits.',
                    style: TextStyle(fontSize: 12, color: muted, height: 1.5),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // NOTIFICATIONS
              _sectionTitle('Notifications'),
              _settingsCard(
                children: [
                  _switchSetting(
                    title: 'Low Battery Alerts',
                    description: 'Receive alerts when battery is low.',
                    value: lowBatteryNotifications,
                    onChanged: (value) {
                      setState(() => lowBatteryNotifications = value);
                    },
                  ),
                  const Divider(height: 20),
                  _switchSetting(
                    title: 'Energy Updates',
                    description: 'Receive updates about energy usage.',
                    value: energyNotifications,
                    onChanged: (value) {
                      setState(() => energyNotifications = value);
                    },
                  ),
                  const Divider(height: 20),
                  _switchSetting(
                    title: 'Device Alerts',
                    description: 'Receive device connection notifications.',
                    value: deviceNotifications,
                    onChanged: (value) {
                      setState(() => deviceNotifications = value);
                    },
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // DEVICE CONNECTION
              _sectionTitle('Device Connection'),
              _settingsCard(
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF4DF),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.memory,
                          color: Color(0xFFB7791F),
                          size: 25,
                        ),
                      ),
                      const SizedBox(width: 13),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ESP32 Controller',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: navy,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Not connected',
                              style: TextStyle(fontSize: 13, color: muted),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF4DF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'Offline',
                          style: TextStyle(
                            color: Color(0xFF9A6416),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Device configuration and connection management '
                    'will be available after ESP32 integration.',
                    style: TextStyle(fontSize: 12, color: muted, height: 1.5),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // ACCOUNT
              _sectionTitle('Account'),
              _settingsCard(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F0F8),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.person_outline,
                          color: navy,
                          size: 29,
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              userName,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: navy,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'HySEM Account',
                              style: TextStyle(fontSize: 13, color: muted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 28),
                  _accountInfo(
                    icon: Icons.email_outlined,
                    title: 'Email Address',
                    value: userEmail,
                  ),
                  const Divider(height: 22),
                  InkWell(
                    onTap: _logout,
                    borderRadius: BorderRadius.circular(10),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Icon(
                            Icons.logout,
                            color: Color(0xFFDC5555),
                            size: 22,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Log Out',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFDC5555),
                              ),
                            ),
                          ),
                          Icon(Icons.chevron_right, color: muted),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),
              const Center(
                child: Text(
                  'HySEM • Smart Energy Management',
                  style: TextStyle(color: muted, fontSize: 12),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  // SECTION TITLE
  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: navy,
        ),
      ),
    );
  }

  // WHITE SETTINGS CARD
  Widget _settingsCard({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8EDF3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  // BATTERY SLIDER
  Widget _sliderSetting({
    required String title,
    required String description,
    required double value,
    required ValueChanged<double> onChanged,
    required double min,
    required double max,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: navy,
                ),
              ),
            ),
            Text(
              '${value.round()}%',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: teal,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          description,
          style: const TextStyle(fontSize: 12, color: muted, height: 1.4),
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: (max - min).round(),
          activeColor: teal,
          inactiveColor: const Color(0xFFE2E8F0),
          onChanged: onChanged,
        ),
      ],
    );
  }

  // NOTIFICATION SWITCH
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
                  color: navy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: const TextStyle(fontSize: 12, color: muted),
              ),
            ],
          ),
        ),
        Switch(value: value, activeThumbColor: teal, onChanged: onChanged),
      ],
    );
  }

  // ACCOUNT INFORMATION
  Widget _accountInfo({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: muted, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 12, color: muted)),
              const SizedBox(height: 5),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: navy,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // LOG OUT
  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Log Out'),
          content: const Text(
            'Are you sure you want to log out of your HySEM account?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC5555),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Log Out'),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) return;

    try {
      await supabase.auth.signOut();

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const WelcomeScreen()),
        (route) => false,
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to log out. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
