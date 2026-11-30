import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'welcome_screen.dart';
import 'appliances_screen.dart';
import 'appliance_store.dart';
import 'scenarios_screen.dart';
import 'scenario_store.dart';
import 'history_screen.dart';
import 'settings_screen.dart';
import 'notifications_screen.dart';
import 'notification_store.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const Color navy = Color(0xFF17365D);
  static const Color teal = Color(0xFF0D9488);
  static const Color background = Color(0xFFF7F9FC);

  final ApplianceStore _store = ApplianceStore.instance;
  final ScenarioStore _scenarioStore = ScenarioStore.instance;
  final NotificationStore _notificationStore = NotificationStore.instance;

  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();

    _store.addListener(_onStoreChanged);
    _scenarioStore.addListener(_onStoreChanged);
    _notificationStore.addListener(_onStoreChanged);
  }

  void _onStoreChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreChanged);
    _scenarioStore.removeListener(_onStoreChanged);
    _notificationStore.removeListener(_onStoreChanged);
    super.dispose();
  }

  Future<void> _logout() async {
    try {
      await Supabase.instance.client.auth.signOut();

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const WelcomeScreen()),
        (route) => false,
      );
    } on AuthException catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  void _openNotifications() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const NotificationsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildDashboard(),
      const AppliancesScreen(),
      const ScenariosScreen(),
      const HistoryScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: IndexedStack(index: _selectedIndex, children: pages),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        backgroundColor: Colors.white,
        indicatorColor: teal.withValues(alpha: 0.12),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard, color: teal),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.electrical_services_outlined),
            selectedIcon: Icon(Icons.electrical_services, color: teal),
            label: 'Appliances',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_outlined),
            selectedIcon: Icon(Icons.tune, color: teal),
            label: 'Scenarios',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart, color: teal),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings, color: teal),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  // DASHBOARD

  Widget _buildDashboard() {
    final int totalConsumption = _store.totalConsumption;
    final int runningCount = _store.runningCount;
    final int totalCount = _store.totalCount;

    final activeScenario = _scenarioStore.activeScenario;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // HEADER
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'HySEM',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),
                    Text(
                      'Smart Energy Management',
                      style: TextStyle(fontSize: 13, color: Colors.blueGrey),
                    ),
                  ],
                ),
              ),

              // NOTIFICATIONS
              IconButton(
                onPressed: _openNotifications,
                tooltip: 'Notifications',
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(
                      Icons.notifications_none_rounded,
                      color: navy,
                      size: 28,
                    ),
                    if (_notificationStore.unreadCount > 0)
                      Positioned(
                        top: -7,
                        right: -8,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          constraints: const BoxConstraints(
                            minWidth: 19,
                            minHeight: 19,
                          ),
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              _notificationStore.unreadCount > 99
                                  ? '99+'
                                  : '${_notificationStore.unreadCount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // LOGOUT
              IconButton(
                onPressed: _logout,
                icon: const Icon(Icons.logout, color: navy, size: 25),
                tooltip: 'Logout',
              ),
            ],
          ),

          const SizedBox(height: 24),

          // ENERGY OVERVIEW
          const Text(
            'Energy Overview',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 14),

          // ESP32 CONNECTION STATUS
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE5EAF0)),
            ),
            child: const Row(
              children: [
                Icon(Icons.circle, color: Colors.orange, size: 12),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'ESP32 connection',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: navy,
                    ),
                  ),
                ),
                Text(
                  'Not connected',
                  style: TextStyle(
                    color: Colors.orange,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          // ENERGY SOURCES
          const Text(
            'Energy Sources',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 13),

          Row(
            children: [
              Expanded(
                child: _sourceCard(
                  title: 'Solar',
                  value: '1,250',
                  unit: 'W',
                  icon: Icons.wb_sunny_outlined,
                  color: Colors.orange,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _sourceCard(
                  title: 'Battery',
                  value: '78%',
                  unit: '12.8 V',
                  icon: Icons.battery_charging_full,
                  color: teal,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _sourceCard(
                  title: 'Grid',
                  value: 'Available',
                  unit: 'Public grid',
                  icon: Icons.electrical_services,
                  color: Colors.blue,
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          // TOTAL HOUSEHOLD CONSUMPTION
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [navy, Color(0xFF285887)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Total Household Consumption',
                  style: TextStyle(color: Colors.white70, fontSize: 15),
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      totalConsumption.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 40,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 7),
                      child: Text(
                        'W',
                        style: TextStyle(color: Colors.white70, fontSize: 19),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Current appliance power usage',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // ENERGY FLOW
          const Text(
            'Energy Flow',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 14),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE5EAF0)),
            ),
            child: Column(
              children: [
                // ACTIVE ENERGY SOURCE
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF6E8),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.wb_sunny_rounded,
                        color: Colors.orange,
                        size: 36,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'CURRENT ENERGY SOURCE',
                        style: TextStyle(
                          color: Colors.blueGrey,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.7,
                        ),
                      ),
                      SizedBox(height: 7),
                      Text(
                        'Solar',
                        style: TextStyle(
                          color: navy,
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        '1,250 W',
                        style: TextStyle(
                          color: Colors.orange,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Power supplied',
                        style: TextStyle(color: Colors.blueGrey, fontSize: 14),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                const Icon(Icons.arrow_downward_rounded, color: teal, size: 32),

                const SizedBox(height: 14),

                // HOUSEHOLD LOADS
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF5F4),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.home_rounded, color: navy, size: 36),
                      const SizedBox(height: 10),
                      const Text(
                        'HOUSEHOLD LOADS',
                        style: TextStyle(
                          color: Colors.blueGrey,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        '$totalConsumption W',
                        style: const TextStyle(
                          color: navy,
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Current appliance consumption',
                        style: TextStyle(color: Colors.blueGrey, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // ACTIVE SCENARIO AND ACTIVE APPLIANCES
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ACTIVE SCENARIO
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF3FA),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: const Color(0xFFE5EAF0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.tune, color: navy, size: 28),
                      const SizedBox(height: 12),
                      const Text(
                        'ACTIVE SCENARIO',
                        style: TextStyle(
                          color: Colors.blueGrey,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        activeScenario?.name ?? 'None',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: navy,
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: activeScenario != null
                              ? const Color(0xFFDCEFE5)
                              : const Color(0xFFE9EDF2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          activeScenario != null ? 'Active' : 'Not selected',
                          style: TextStyle(
                            color: activeScenario != null
                                ? const Color(0xFF23804D)
                                : Colors.blueGrey,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        activeScenario == null
                            ? 'Choose a scenario to manage energy.'
                            : 'Battery reserve: '
                                  '${activeScenario.batteryReservePercent}%',
                        style: const TextStyle(
                          color: Colors.blueGrey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 12),

              // ACTIVE APPLIANCES
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF5F4),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: const Color(0xFFE5EAF0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.electrical_services,
                        color: teal,
                        size: 28,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'ACTIVE APPLIANCES',
                        style: TextStyle(
                          color: Colors.blueGrey,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        '$runningCount / $totalCount',
                        style: const TextStyle(
                          color: navy,
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCEFE5),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'Running',
                          style: TextStyle(
                            color: Color(0xFF23804D),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Appliances currently ON',
                        style: TextStyle(color: Colors.blueGrey, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // RECENT UPDATES
          const Text(
            'Recent Updates',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE5EAF0)),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: teal, size: 28),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'No recent alerts. System updates will appear here.',
                    style: TextStyle(fontSize: 14, color: Colors.blueGrey),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ENERGY SOURCE CARD

  Widget _sourceCard({
    required String title,
    required String value,
    required String unit,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE5EAF0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(height: 13),
          Text(
            title,
            style: const TextStyle(color: Colors.blueGrey, fontSize: 14),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                color: navy,
                fontWeight: FontWeight.bold,
                fontSize: 19,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            unit,
            style: const TextStyle(color: Colors.blueGrey, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
