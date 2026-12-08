import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/energy_system_config.dart';
import '../models/energy_readings.dart';

import '../services/weather_service.dart';
import '../services/energy_readings_service.dart';
import '../services/energy_readings_realtime_service.dart';
import '../services/energy_management_service.dart';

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
  // HySEM natural color palette
  static const Color forestGreen = Color(0xFF183D32);
  static const Color gold = Color(0xFFB89A58);
  static const Color cream = Color(0xFFF2EBDD);
  static const Color charcoal = Color(0xFF536057);
  static const Color cardColor = Color(0xFFFAF8F1);
  static const Color borderColor = Color(0xFFE5DDCA);
  static const Color softGreen = Color(0xFFE7EEE7);

  final ApplianceStore _store = ApplianceStore.instance;
  final ScenarioStore _scenarioStore = ScenarioStore.instance;
  final NotificationStore _notificationStore = NotificationStore.instance;

  final WeatherService _weatherService = WeatherService();

  final EnergyReadingsService _readingsService = EnergyReadingsService();

  final EnergyReadingsRealtimeService _realtimeService =
      EnergyReadingsRealtimeService();

  int _selectedIndex = 0;

  WeatherData? _weather;
  bool _isLoadingWeather = false;
  String? _weatherError;

  EnergyReadings? _latestReadings;

  bool _isListeningToReadings = false;

  @override
  void initState() {
    super.initState();

    _store.addListener(_onStoreChanged);
    _scenarioStore.addListener(_onStoreChanged);
    _notificationStore.addListener(_onStoreChanged);

    _loadWeather();
    _loadAppliances();
  }

  void _onStoreChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  // WEATHER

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

  // LOAD APPLIANCES AND START REALTIME

  Future<void> _loadAppliances() async {
    try {
      await _notificationStore.initialize();
      await _store.initialize();

      if (!mounted) return;

      await _startRealtimeListening();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not load appliances: $error'),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  // SUPABASE REALTIME CONNECTION

  Future<EnergySystemConfig> _loadEnergySystemConfig() async {
    final user = Supabase.instance.client.auth.currentUser;

    if (user == null) {
      throw Exception('User is not authenticated.');
    }

    final settings = await Supabase.instance.client
        .from('user_settings')
        .select(
          'battery_type, battery_capacity_ah, battery_rated_voltage, '
          'battery_min_voltage, battery_max_voltage',
        )
        .eq('user_id', user.id)
        .maybeSingle();

    double? readNumber(String key) {
      final value = settings?[key];
      return value is num ? value.toDouble() : null;
    }

    return EnergySystemConfig(
      batteryType: settings?['battery_type'] as String?,
      batteryCapacityAh: readNumber('battery_capacity_ah'),
      batteryRatedVoltage: readNumber('battery_rated_voltage') ?? 12.0,
      batteryMinVoltage: readNumber('battery_min_voltage'),
      batteryMaxVoltage: readNumber('battery_max_voltage'),
      hasSolar: true,
      hasPublicGrid: true,
    );
  }

  Future<void> _evaluateEnergyReading(EnergyReadings readings) async {
    try {
      // Load the latest saved configuration so changes made in Settings
      // are applied without requiring an app restart.
      final config = await _loadEnergySystemConfig();

      await EnergyManagementService.evaluateAndNotify(
        config: config,
        readings: readings,
      );
    } catch (error, stackTrace) {
      debugPrint('Energy evaluation failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _startRealtimeListening() async {
    if (_isListeningToReadings) return;

    try {
      await _realtimeService.startListening(
        onReading: (readings) {
          debugPrint(
            'REALTIME READING RECEIVED: '
            'Battery: ${readings.batteryVoltage}V, '
            'Solar: ${readings.solarPower}W, '
            'Consumption: ${readings.householdConsumption}W, '
            'Grid: ${readings.gridAvailable}',
          );

          if (mounted) {
            setState(() {
              _latestReadings = readings;
            });
          }

          // Evaluate readings using the battery configuration saved in Settings.
          unawaited(_evaluateEnergyReading(readings));
        },
      );

      _isListeningToReadings = true;

      debugPrint('HySEM is listening for energy readings.');

      // Retrieve the latest reading already stored in Supabase.
      final latest = await _readingsService.getLatestReadings();

      if (!mounted) return;

      if (latest != null &&
          (_latestReadings == null ||
              latest.recordedAt.isAfter(_latestReadings!.recordedAt))) {
        setState(() {
          _latestReadings = latest;
        });
      }
    } catch (error) {
      debugPrint('Realtime connection failed: $error');
    }
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreChanged);
    _scenarioStore.removeListener(_onStoreChanged);
    _notificationStore.removeListener(_onStoreChanged);

    unawaited(_realtimeService.stopListening());

    super.dispose();
  }

  // LOGOUT

  Future<void> _logout() async {
    try {
      await _realtimeService.stopListening();
      _isListeningToReadings = false;

      _notificationStore.clearForLogout();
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
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Logout failed: $error')));
    }
  }

  // OPEN NOTIFICATIONS

  void _openNotifications() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
    );
  }

  // MAIN BUILD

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
      backgroundColor: cream,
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
        backgroundColor: cardColor,
        indicatorColor: softGreen,
        elevation: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>((states) {
          return TextStyle(
            color: states.contains(WidgetState.selected)
                ? forestGreen
                : charcoal,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            fontSize: 11,
          );
        }),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined, color: charcoal),
            selectedIcon: Icon(Icons.dashboard, color: forestGreen),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.electrical_services_outlined, color: charcoal),
            selectedIcon: Icon(Icons.electrical_services, color: forestGreen),
            label: 'Appliances',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_outlined, color: charcoal),
            selectedIcon: Icon(Icons.tune, color: forestGreen),
            label: 'Scenarios',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined, color: charcoal),
            selectedIcon: Icon(Icons.bar_chart, color: forestGreen),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined, color: charcoal),
            selectedIcon: Icon(Icons.settings, color: forestGreen),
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
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 25),
          _buildConnectionAndWeather(),
          const SizedBox(height: 28),
          _buildEnergyOverview(),
          const SizedBox(height: 28),
          _buildDistribution(),
          const SizedBox(height: 28),
          _buildScenario(activeScenario),
          const SizedBox(height: 28),
          _buildSystemStatus(runningCount, totalCount),
          const SizedBox(height: 28),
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
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'HySEM',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: forestGreen,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: 3),
              const Text(
                'Smart Energy Management',
                style: TextStyle(color: charcoal, fontSize: 13),
              ),
            ],
          ),
        ),
        _headerAction(
          icon: Icons.notifications_none_rounded,
          tooltip: 'Alerts',
          onTap: _openNotifications,
          badge: unread > 0 ? (unread > 99 ? '99+' : '$unread') : null,
        ),
        const SizedBox(width: 9),
        _headerAction(
          icon: Icons.logout_rounded,
          tooltip: 'Log out',
          onTap: _logout,
        ),
      ],
    );
  }

  Widget _headerAction({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    String? badge,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: cardColor,
          borderRadius: BorderRadius.circular(11),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(11),
            child: SizedBox(
              width: 43,
              height: 43,
              child: Tooltip(
                message: tooltip,
                child: Icon(icon, color: forestGreen, size: 21),
              ),
            ),
          ),
        ),
        if (badge != null)
          Positioned(
            right: -5,
            top: -6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
              decoration: const BoxDecoration(
                color: gold,
                borderRadius: BorderRadius.all(Radius.circular(10)),
              ),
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
      ],
    );
  }

  // CONNECTION AND WEATHER

  Widget _buildConnectionAndWeather() {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _buildConnectionStatus()),
          const SizedBox(width: 12),
          Expanded(child: _buildWeather()),
        ],
      ),
    );
  }

  Widget _buildConnectionStatus() {
    final hasReadings = _latestReadings != null;

    return Container(
      padding: const EdgeInsets.fromLTRB(13, 13, 10, 13),
      decoration: _sectionDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'CLOUD CONNECTION',
            style: TextStyle(
              color: charcoal,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 12),
          const Row(
            children: [
              Icon(Icons.cloud_done_outlined, color: forestGreen, size: 21),
              SizedBox(width: 7),
              Text(
                'Supabase',
                style: TextStyle(
                  color: forestGreen,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: hasReadings ? forestGreen : gold,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  hasReadings ? 'Live data received' : 'Waiting for data',
                  style: const TextStyle(
                    color: charcoal,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          const Text(
            'ESP32 hardware connection pending',
            style: TextStyle(color: charcoal, fontSize: 10),
          ),
        ],
      ),
    );
  }

  // WEATHER

  Widget _buildWeather() {
    IconData weatherIcon = Icons.cloud_outlined;
    Color weatherColor = charcoal;

    if (_weather != null) {
      final code = _weather!.weatherCode;

      if (code == 0) {
        weatherIcon = Icons.wb_sunny_outlined;
        weatherColor = gold;
      } else if ([1, 2].contains(code)) {
        weatherIcon = Icons.cloud_queue_outlined;
      } else if ([3, 45, 48].contains(code)) {
        weatherIcon = Icons.cloud_outlined;
      } else if ([95, 96, 99].contains(code)) {
        weatherIcon = Icons.thunderstorm_outlined;
      } else {
        weatherIcon = Icons.water_drop_outlined;
      }
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(13, 13, 10, 13),
      decoration: _sectionDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'LOCAL WEATHER',
            style: TextStyle(
              color: charcoal,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(weatherIcon, color: weatherColor, size: 20),
              const SizedBox(width: 6),
              if (_weather != null)
                Text(
                  '${_weather!.temperature.round()}°C',
                  style: const TextStyle(
                    color: forestGreen,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                )
              else if (_isLoadingWeather)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: forestGreen,
                  ),
                )
              else
                const Text(
                  '--°C',
                  style: TextStyle(
                    color: forestGreen,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (_weather != null)
            Text(
              _weather!.condition,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: charcoal, fontSize: 11),
            )
          else if (_isLoadingWeather)
            const Text(
              'Getting weather...',
              style: TextStyle(color: charcoal, fontSize: 10),
            )
          else
            Text(
              _weatherError ?? 'Weather unavailable',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: charcoal, fontSize: 10),
            ),
          if (_weather == null && !_isLoadingWeather)
            GestureDetector(
              onTap: _loadWeather,
              child: const Padding(
                padding: EdgeInsets.only(top: 5),
                child: Text(
                  'Try again',
                  style: TextStyle(
                    color: forestGreen,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // LIVE ENERGY OVERVIEW

  Widget _buildEnergyOverview() {
    final readings = _latestReadings;

    final solar = readings?.solarPower;
    final batteryVoltage = readings?.batteryVoltage;
    final consumption = readings?.householdConsumption;
    final gridAvailable = readings?.gridAvailable;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading('Energy Overview'),
        const SizedBox(height: 5),
        const Text(
          'Live energy readings',
          style: TextStyle(color: charcoal, fontSize: 12),
        ),
        const SizedBox(height: 14),
        Container(
          decoration: _sectionDecoration(),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _energyReading(
                      title: 'Solar Production',
                      value: solar == null ? '--' : solar.round().toString(),
                      unit: 'W',
                      detail: 'Power generated',
                      accent: gold,
                    ),
                  ),
                  Container(width: 1, height: 83, color: borderColor),
                  Expanded(
                    child: _energyReading(
                      title: 'Battery Voltage',
                      value: batteryVoltage == null
                          ? '--'
                          : batteryVoltage.toStringAsFixed(1),
                      unit: 'V',
                      detail: 'Battery specifications pending',
                      accent: forestGreen,
                    ),
                  ),
                ],
              ),
              Container(height: 1, color: borderColor),
              Row(
                children: [
                  Expanded(
                    child: _energyReading(
                      title: 'Grid Status',
                      value: gridAvailable == null
                          ? '--'
                          : gridAvailable
                          ? 'Available'
                          : 'Unavailable',
                      unit: '',
                      detail: 'Public electricity',
                      accent: gridAvailable == false ? gold : forestGreen,
                    ),
                  ),
                  Container(width: 1, height: 83, color: borderColor),
                  Expanded(
                    child: _energyReading(
                      title: 'Home Consumption',
                      value: consumption == null
                          ? '--'
                          : consumption.round().toString(),
                      unit: 'W',
                      detail: 'Household power',
                      accent: charcoal,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 9),
        Text(
          readings == null
              ? 'Waiting for energy readings from Supabase'
              : 'Latest reading: ${readings.recordedAt.toLocal()}',
          style: const TextStyle(color: charcoal, fontSize: 10),
        ),
      ],
    );
  }

  Widget _energyReading({
    required String title,
    required String value,
    required String unit,
    required String detail,
    required Color accent,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: charcoal,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 9),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: value,
                    style: TextStyle(
                      color: accent,
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (unit.isNotEmpty)
                    TextSpan(
                      text: ' $unit',
                      style: TextStyle(
                        color: accent,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            detail,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: charcoal, fontSize: 10),
          ),
        ],
      ),
    );
  }

  // ENERGY DISTRIBUTION
  // This section remains illustrative until historical
  // source-energy measurements are implemented.

  Widget _buildDistribution() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading('Energy Distribution'),
        const SizedBox(height: 5),
        const Text(
          'Illustrative share of energy sources',
          style: TextStyle(color: charcoal, fontSize: 12),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _sectionDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: const Row(
                  children: [
                    Expanded(
                      flex: 68,
                      child: SizedBox(
                        height: 10,
                        child: ColoredBox(color: gold),
                      ),
                    ),
                    Expanded(
                      flex: 18,
                      child: SizedBox(
                        height: 10,
                        child: ColoredBox(color: forestGreen),
                      ),
                    ),
                    Expanded(
                      flex: 14,
                      child: SizedBox(
                        height: 10,
                        child: ColoredBox(color: charcoal),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 17),
              const Row(
                children: [
                  Expanded(
                    child: _DistributionSource(
                      color: gold,
                      title: 'Solar',
                      value: '68%',
                    ),
                  ),
                  Expanded(
                    child: _DistributionSource(
                      color: forestGreen,
                      title: 'Battery',
                      value: '18%',
                    ),
                  ),
                  Expanded(
                    child: _DistributionSource(
                      color: charcoal,
                      title: 'Grid',
                      value: '14%',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ACTIVE SCENARIO

  Widget _buildScenario(dynamic activeScenario) {
    final hasScenario = activeScenario != null;

    final scenarioName = hasScenario
        ? activeScenario.name.toString()
        : 'Not selected';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading('Energy Management'),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: forestGreen,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ACTIVE SCENARIO',
                      style: TextStyle(
                        color: Color(0xFFD5DCCF),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      scenarioName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      hasScenario
                          ? 'Your selected energy management scenario'
                          : 'Choose a scenario for your home',
                      style: const TextStyle(
                        color: Color(0xFFE0E8DF),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              TextButton(
                onPressed: () {
                  setState(() {
                    _selectedIndex = 2;
                  });
                },
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFE5D2A6),
                ),
                child: const Text(
                  'View',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // SYSTEM STATUS

  Widget _buildSystemStatus(int running, int total) {
    final progress = total == 0 ? 0.0 : running / total;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading('System Status'),
        const SizedBox(height: 5),
        const Text(
          'Overview of your home appliances',
          style: TextStyle(color: charcoal, fontSize: 12),
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: _sectionDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'RUNNING',
                          style: TextStyle(
                            color: charcoal,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '$running',
                          style: const TextStyle(
                            color: forestGreen,
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Text(
                          'Appliances switched on',
                          style: TextStyle(color: charcoal, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                  Container(width: 1, height: 65, color: borderColor),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'TOTAL APPLIANCES',
                            style: TextStyle(
                              color: charcoal,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '$total',
                            style: const TextStyle(
                              color: charcoal,
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Text(
                            'Added to your system',
                            style: TextStyle(color: charcoal, fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Divider(color: borderColor, height: 1),
              const SizedBox(height: 15),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Appliance activity',
                    style: TextStyle(
                      color: forestGreen,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    total == 0 ? '0%' : '${(progress * 100).round()}%',
                    style: const TextStyle(
                      color: forestGreen,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  minHeight: 8,
                  backgroundColor: softGreen,
                  color: forestGreen,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                total == 0
                    ? 'No appliances added yet'
                    : '$running out of $total appliances are running',
                style: const TextStyle(color: charcoal, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // RECENT UPDATES

  Widget _buildRecentUpdates() {
    final unread = _notificationStore.unreadCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: _sectionHeading('Recent Updates')),
            TextButton(
              onPressed: _openNotifications,
              style: TextButton.styleFrom(foregroundColor: forestGreen),
              child: const Text(
                'See All',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: forestGreen,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  unread > 0
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_none_rounded,
                  color: const Color(0xFFE5D2A6),
                  size: 21,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      unread == 0
                          ? 'All caught up'
                          : 'You have $unread unread update${unread == 1 ? '' : 's'}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      unread == 0
                          ? 'Your system updates and alerts will appear here.'
                          : 'Check your notifications to see what needs your attention.',
                      style: const TextStyle(
                        color: Color(0xFFE0E8DF),
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _openNotifications,
                tooltip: 'Open notifications',
                icon: const Icon(
                  Icons.arrow_forward_rounded,
                  color: Color(0xFFE5D2A6),
                  size: 21,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // SECTION HEADING

  Widget _sectionHeading(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: forestGreen,
        fontSize: 19,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
    );
  }

  // COMMON SECTION DECORATION

  BoxDecoration _sectionDecoration() {
    return BoxDecoration(
      color: cardColor,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: borderColor),
    );
  }
}

// ENERGY DISTRIBUTION LABEL

class _DistributionSource extends StatelessWidget {
  final Color color;
  final String title;
  final String value;

  const _DistributionSource({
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
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(color: Color(0xFF536057), fontSize: 10),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  color: Color(0xFF183D32),
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
