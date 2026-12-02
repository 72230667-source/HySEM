import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/weather_service.dart';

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
  final WeatherService _weatherService = WeatherService();

  int _selectedIndex = 0;

  WeatherData? _weather;
  bool _isLoadingWeather = false;
  String? _weatherError;

  @override
  void initState() {
    super.initState();

    _store.addListener(_onStoreChanged);
    _scenarioStore.addListener(_onStoreChanged);
    _notificationStore.addListener(_onStoreChanged);

    _loadWeather();
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadWeather() async {
    if (!mounted || _isLoadingWeather) return;

    setState(() {
      _isLoadingWeather = true;
      _weatherError = null;
    });

    try {
      final result = await _weatherService.fetchCurrentWeather();

      if (!mounted) return;

      setState(() {
        _weather = result;
        _weatherError = null;
        _isLoadingWeather = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _weatherError = error.toString().replaceFirst('Exception: ', '');
        _isLoadingWeather = false;
      });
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
        MaterialPageRoute(builder: (_) => const WelcomeScreen()),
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
      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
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
          setState(() => _selectedIndex = index);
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

  // MAIN DASHBOARD

  Widget _buildDashboard() {
    final runningCount = _store.runningCount;
    final totalCount = _store.totalCount;
    final activeScenario = _scenarioStore.activeScenario;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 14),

          _buildEsp32Status(),
          const SizedBox(height: 10),

          _buildWeatherCard(),
          const SizedBox(height: 16),

          _buildEnergyDiagram(),
          const SizedBox(height: 18),

          SizedBox(
            height: 218,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildDistributionCard(height: 218)),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildScenarioCard(activeScenario, height: 218),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          _buildSystemStatus(runningCount, totalCount),
          const SizedBox(height: 22),

          _buildRecentUpdates(),
        ],
      ),
    );
  }

  // HEADER

  Widget _buildHeader() {
    final unread = _notificationStore.unreadCount;

    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'HySEM',
                style: TextStyle(
                  fontSize: 29,
                  fontWeight: FontWeight.bold,
                  color: navy,
                  letterSpacing: -0.8,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Smart Energy Management',
                style: TextStyle(fontSize: 13, color: Colors.blueGrey),
              ),
            ],
          ),
        ),
        _headerButton(
          icon: Icons.notifications_none_rounded,
          color: const Color(0xFFE4F6F3),
          onTap: _openNotifications,
          badge: unread > 0 ? (unread > 99 ? '99+' : '$unread') : null,
        ),
        const SizedBox(width: 10),
        _headerButton(
          icon: Icons.logout_rounded,
          color: const Color(0xFFEAF2FA),
          onTap: _logout,
        ),
      ],
    );
  }

  Widget _headerButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    String? badge,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: color,
          borderRadius: BorderRadius.circular(15),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(15),
            child: SizedBox(
              width: 47,
              height: 47,
              child: Icon(icon, color: navy, size: 23),
            ),
          ),
        ),
        if (badge != null)
          Positioned(
            right: -5,
            top: -5,
            child: Container(
              padding: const EdgeInsets.all(4),
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  badge,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ESP32 CONNECTION STATUS

  Widget _buildEsp32Status() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: _cardDecoration(radius: 16),
      child: Row(
        children: [
          const Icon(Icons.memory_rounded, color: navy, size: 23),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ESP32 Device',
                  style: TextStyle(
                    color: navy,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Waiting for device connection',
                  style: TextStyle(color: Colors.blueGrey, fontSize: 11),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF1E6),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Not Connected',
              style: TextStyle(
                color: Color(0xFFB96A20),
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // WEATHER CARD

  Widget _buildWeatherCard() {
    IconData weatherIcon = Icons.cloud_rounded;
    Color weatherColor = const Color(0xFFE3A12F);

    if (_weather != null) {
      final code = _weather!.weatherCode;

      if (code == 0) {
        weatherIcon = Icons.wb_sunny_rounded;
        weatherColor = const Color(0xFFE3A12F);
      } else if ([1, 2].contains(code)) {
        weatherIcon = Icons.cloud_queue_rounded;
      } else if ([3, 45, 48].contains(code)) {
        weatherIcon = Icons.cloud_rounded;
        weatherColor = Colors.blueGrey;
      } else if ([95, 96, 99].contains(code)) {
        weatherIcon = Icons.thunderstorm_rounded;
        weatherColor = Colors.indigo;
      } else if ([71, 73, 75, 77, 85, 86].contains(code)) {
        weatherIcon = Icons.ac_unit_rounded;
        weatherColor = Colors.lightBlue;
      } else {
        weatherIcon = Icons.water_drop_rounded;
        weatherColor = Colors.blue;
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: _cardDecoration(radius: 16),
      child: Row(
        children: [
          Icon(weatherIcon, color: weatherColor, size: 29),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Local Weather',
                  style: TextStyle(
                    color: navy,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 3),
                if (_isLoadingWeather)
                  const Text(
                    'Getting weather...',
                    style: TextStyle(color: Colors.blueGrey, fontSize: 11),
                  )
                else if (_weatherError != null)
                  Text(
                    _weatherError!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.blueGrey,
                      fontSize: 11,
                    ),
                  )
                else if (_weather != null)
                  Text(
                    _weather!.condition,
                    style: const TextStyle(
                      color: Colors.blueGrey,
                      fontSize: 11,
                    ),
                  )
                else
                  const Text(
                    'Weather unavailable',
                    style: TextStyle(color: Colors.blueGrey, fontSize: 11),
                  ),
              ],
            ),
          ),
          if (_weather != null)
            Text(
              '${_weather!.temperature.round()}°C',
              style: const TextStyle(
                color: navy,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            )
          else if (_isLoadingWeather)
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: teal),
            )
          else
            IconButton(
              onPressed: _loadWeather,
              icon: const Icon(Icons.refresh_rounded, color: teal),
              tooltip: 'Retry weather',
            ),
        ],
      ),
    );
  }

  // HOUSE IMAGE / ENERGY OVERVIEW

  Widget _buildEnergyDiagram() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isPhone = constraints.maxWidth < 420;

        return Container(
          width: double.infinity,
          decoration: _cardDecoration(radius: 20),
          clipBehavior: Clip.antiAlias,
          child: AspectRatio(
            aspectRatio: isPhone ? 1.78 : 2.05,
            child: LayoutBuilder(
              builder: (context, imageConstraints) {
                final width = imageConstraints.maxWidth;
                final compact = width < 380;

                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      'assets/images/energy_home_scene.png',
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: const Color(0xFFEAF2F8),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.all(18),
                          child: const Text(
                            'House image missing.\n'
                            'Add assets/images/energy_home_scene.png',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: navy, fontSize: 12),
                          ),
                        );
                      },
                    ),
                    const Positioned.fill(
                      child: ColoredBox(color: Color(0x08000000)),
                    ),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: navy.withValues(alpha: 0.97),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.18),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          'Energy Overview',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: compact ? 13 : 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: compact ? 48 : 52,
                      left: 8,
                      child: _readingPanel(
                        title: 'SOLAR',
                        value: '1,250 W',
                        color: const Color(0xFFE39A24),
                        icon: Icons.wb_sunny_rounded,
                        compact: compact,
                      ),
                    ),
                    Positioned(
                      top: compact ? 48 : 52,
                      right: 8,
                      child: _readingPanel(
                        title: 'GRID',
                        value: 'Available',
                        color: const Color(0xFF168F86),
                        icon: Icons.electric_bolt_rounded,
                        compact: compact,
                      ),
                    ),
                    Positioned(
                      bottom: 8,
                      left: 8,
                      child: _readingPanel(
                        title: 'BATTERY',
                        value: '78% • 12.8 V',
                        color: const Color(0xFF347DB5),
                        icon: Icons.battery_charging_full_rounded,
                        compact: compact,
                      ),
                    ),
                    Positioned(
                      bottom: 8,
                      right: 8,
                      child: _readingPanel(
                        title: 'HOUSEHOLD',
                        value: '850 W',
                        color: navy,
                        icon: Icons.home_rounded,
                        compact: compact,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _readingPanel({
    required String title,
    required String value,
    required Color color,
    required IconData icon,
    required bool compact,
  }) {
    return Container(
      width: compact ? 126 : 151,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 10,
        vertical: compact ? 7 : 8,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.97),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: compact ? 18 : 20),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.blueGrey.shade700,
                    fontSize: compact ? 8.5 : 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.45,
                  ),
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      color: color,
                      fontSize: compact ? 12.5 : 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ENERGY DISTRIBUTION CARD

  Widget _buildDistributionCard({required double height}) {
    return Container(
      height: height,
      padding: const EdgeInsets.fromLTRB(10, 13, 9, 10),
      decoration: _cardDecoration(radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.pie_chart_rounded, color: navy, size: 18),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Energy Distribution',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: navy,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                flex: 5,
                child: Center(
                  child: SizedBox(
                    width: 88,
                    height: 88,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CustomPaint(
                          size: const Size(88, 88),
                          painter: _DistributionChartPainter(),
                        ),
                        const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '68%',
                              style: TextStyle(
                                color: navy,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Solar',
                              style: TextStyle(color: navy, fontSize: 10),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 5),
              const Expanded(
                flex: 4,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _CompactLegendItem(
                      color: Colors.orange,
                      title: 'Solar',
                      value: '68%',
                    ),
                    SizedBox(height: 12),
                    _CompactLegendItem(
                      color: teal,
                      title: 'Battery',
                      value: '18%',
                    ),
                    SizedBox(height: 12),
                    _CompactLegendItem(
                      color: Colors.blue,
                      title: 'Grid',
                      value: '14%',
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Spacer(),
        ],
      ),
    );
  }

  // ACTIVE SCENARIO CARD

  Widget _buildScenarioCard(dynamic activeScenario, {required double height}) {
    final hasScenario = activeScenario != null;

    final scenarioName = hasScenario
        ? activeScenario.name.toString()
        : 'Not selected';

    return Container(
      height: height,
      padding: const EdgeInsets.fromLTRB(11, 13, 10, 10),
      decoration: _cardDecoration(radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Active Scenario',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: navy,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (hasScenario)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD5F5E7),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'ACTIVE',
                    style: TextStyle(
                      color: Color(0xFF176A50),
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const Spacer(),
          Center(
            child: Container(
              width: 58,
              height: 58,
              decoration: const BoxDecoration(
                color: Color(0xFFE2F5F2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.eco_rounded, color: teal, size: 39),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              scenarioName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: navy,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hasScenario
                ? 'Your selected energy management scenario.'
                : 'Select a scenario to manage your energy.',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF385A86),
              fontSize: 10,
              height: 1.2,
            ),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () => setState(() => _selectedIndex = 2),
              style: TextButton.styleFrom(
                foregroundColor: teal,
                backgroundColor: const Color(0xFFE4F6F3),
                padding: const EdgeInsets.symmetric(vertical: 7),
                minimumSize: const Size(0, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: const Text(
                'View Scenarios',
                maxLines: 1,
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // SYSTEM STATUS

  Widget _buildSystemStatus(int running, int total) {
    final progress = total == 0 ? 0.0 : running / total;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.home_rounded, color: navy, size: 23),
              SizedBox(width: 9),
              Text(
                'System Status',
                style: TextStyle(
                  color: navy,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Active Appliances',
                      style: TextStyle(color: Colors.blueGrey, fontSize: 12),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      '$running / $total',
                      style: const TextStyle(
                        color: navy,
                        fontSize: 27,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: LinearProgressIndicator(
                        value: progress.clamp(0.0, 1.0),
                        minHeight: 8,
                        backgroundColor: const Color(0xFFE5EAF0),
                        color: teal,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$running appliances running',
                      style: const TextStyle(
                        color: Colors.blueGrey,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 15),
              Container(width: 1, height: 85, color: const Color(0xFFE5EAF0)),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Registered Appliances',
                      style: TextStyle(color: Colors.blueGrey, fontSize: 12),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      '$total',
                      style: const TextStyle(
                        color: navy,
                        fontSize: 27,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Total appliances added',
                      style: TextStyle(color: Colors.blueGrey, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // RECENT UPDATES

  Widget _buildRecentUpdates() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Recent Updates',
                style: TextStyle(
                  color: navy,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            TextButton(
              onPressed: _openNotifications,
              child: const Text(
                'See All',
                style: TextStyle(color: teal, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: const Row(
            children: [
              Icon(Icons.notifications_active_outlined, color: teal, size: 26),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Your system updates and alerts will appear here.',
                  style: TextStyle(color: Colors.blueGrey, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // SHARED CARD STYLE

  BoxDecoration _cardDecoration({double radius = 19}) {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: const Color(0xFFE5EAF0)),
      boxShadow: [
        BoxShadow(
          color: navy.withValues(alpha: 0.035),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }
}

// SMALL LEGEND ROW

class _CompactLegendItem extends StatelessWidget {
  final Color color;
  final String title;
  final String value;

  const _CompactLegendItem({
    required this.color,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.blueGrey, fontSize: 10),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFF17365D),
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

// ENERGY DISTRIBUTION DONUT CHART

class _DistributionChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(5, 5, size.width - 10, size.height - 10);

    const values = [0.68, 0.18, 0.14];
    const colors = [Colors.orange, Color(0xFF0D9488), Colors.blue];

    const gap = 0.035;
    double startAngle = -math.pi / 2;

    for (int i = 0; i < values.length; i++) {
      final sweep = values[i] * 2 * math.pi - gap;

      final paint = Paint()
        ..color = colors[i]
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += values[i] * 2 * math.pi;
    }
  }

  @override
  bool shouldRepaint(covariant _DistributionChartPainter oldDelegate) {
    return false;
  }
}
