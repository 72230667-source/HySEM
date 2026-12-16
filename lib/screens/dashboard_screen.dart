import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/energy_system_config.dart';
import '../models/energy_readings.dart';

import '../services/weather_service.dart';
import '../services/energy_readings_service.dart';
import '../services/energy_readings_realtime_service.dart';
import '../services/energy_management_service.dart';
import '../services/energy_planning_service.dart';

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

  WeatherOverview? _weatherOverview;
  bool _isLoadingWeather = false;
  String? _weatherError;

  EnergyReadings? _latestReadings;
  EnergyPlanRecommendation? _energyPlanRecommendation;

  bool _isListeningToReadings = false;
  bool _isLoadingEnergyPlan = false;
  bool _planningDataReady = false;

  // Prevents an older calculation from replacing a newer result.
  int _planRequestId = 0;

  @override
  void initState() {
    super.initState();

    _store.addListener(_onPlanningDataChanged);
    _scenarioStore.addListener(_onPlanningDataChanged);
    _notificationStore.addListener(_onStoreChanged);

    _loadWeather();
    _loadAppliances();
  }

  // STORE LISTENERS

  void _onStoreChanged() {
    if (!mounted) return;

    setState(() {});
  }

  void _onPlanningDataChanged() {
    if (!mounted) return;

    setState(() {});

    if (_planningDataReady && _latestReadings != null) {
      unawaited(_refreshEnergyPlan());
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
      final result = await _weatherService.fetchWeatherOverview();

      if (!mounted) return;

      setState(() {
        _weatherOverview = result;
        _weatherError = null;
        _isLoadingWeather = false;
      });

      await _refreshEnergyPlan();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _weatherError = error.toString().replaceFirst('Exception: ', '');
        _isLoadingWeather = false;
      });

      // A recommendation can still be calculated without weather data.
      await _refreshEnergyPlan();
    }
  }

  // APPLIANCES, SCENARIOS AND INITIAL DATA

  Future<void> _loadAppliances() async {
    try {
      await _notificationStore.initialize();
      await _store.initialize();
      await _scenarioStore.initialize();

      if (!mounted) return;

      _planningDataReady = true;

      await _startRealtimeListening();

      if (_latestReadings != null) {
        await _refreshEnergyPlan();
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not load dashboard data: $error'),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  Future<EnergySystemConfig> _loadEnergySystemConfig() async {
    final user = Supabase.instance.client.auth.currentUser;

    if (user == null) {
      throw Exception('User is not authenticated.');
    }

    final settings = await Supabase.instance.client
        .from('user_settings')
        .select(
          'battery_type, battery_capacity_ah, battery_rated_voltage, '
          'battery_min_voltage, battery_max_voltage, max_grid_capacity_w',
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
      maxGridCapacityW: readNumber('max_grid_capacity_w'),
      maxBatteryDischargePowerW: null,
      hasSolar: true,
      hasPublicGrid: true,
    );
  }

  // ENERGY READING EVALUATION

  Future<void> _evaluateEnergyReading(EnergyReadings readings) async {
    try {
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

  // DAILY ENERGY PLAN

  Future<void> _refreshEnergyPlan() async {
    if (!mounted || !_planningDataReady) return;

    final readings = _latestReadings;

    if (readings == null) return;

    // Give every calculation a unique ID.
    // Only the newest calculation is allowed to update the screen.
    final requestId = ++_planRequestId;

    setState(() {
      _isLoadingEnergyPlan = true;
    });

    try {
      final config = await _loadEnergySystemConfig();

      final hourly = _weatherOverview?.hourly ?? [];

      final goodSolar = EnergyPlanningService.hasGoodSolarForecast(hourly);

      final poorSolar = EnergyPlanningService.hasPoorSolarForecast(hourly);

      final recommendation = EnergyPlanningService.recommendScenario(
        hasGoodSolarForecast: goodSolar,
        hasPoorSolarForecast: poorSolar,
        gridAvailable: readings.gridAvailable,
        appliances: _store.appliances,
        config: config,
      );

      if (!mounted || requestId != _planRequestId) return;

      setState(() {
        _energyPlanRecommendation = recommendation;
        _isLoadingEnergyPlan = false;
      });
    } catch (error, stackTrace) {
      debugPrint('Energy planning failed: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted || requestId != _planRequestId) return;

      setState(() {
        // Keep the previous recommendation if recalculation fails.
        _isLoadingEnergyPlan = false;
      });
    }
  }

  // REALTIME CONNECTION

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

          if (!mounted) return;

          final isNewer =
              _latestReadings == null ||
              readings.recordedAt.isAfter(_latestReadings!.recordedAt);

          if (isNewer) {
            setState(() {
              _latestReadings = readings;
            });

            unawaited(_evaluateEnergyReading(readings));
            unawaited(_refreshEnergyPlan());
          }
        },
      );

      _isListeningToReadings = true;

      // Retrieve the latest saved reading when the Dashboard opens.
      // The reading is not rejected because of its age.
      final latest = await _readingsService.getLatestReadings();

      if (!mounted) return;

      if (latest != null &&
          (_latestReadings == null ||
              latest.recordedAt.isAfter(_latestReadings!.recordedAt))) {
        setState(() {
          _latestReadings = latest;
        });

        unawaited(_evaluateEnergyReading(latest));
      }

      if (_latestReadings != null) {
        await _refreshEnergyPlan();
      }
    } catch (error) {
      debugPrint('Realtime connection failed: $error');
    }
  }

  @override
  void dispose() {
    _store.removeListener(_onPlanningDataChanged);
    _scenarioStore.removeListener(_onPlanningDataChanged);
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

  // DASHBOARD

  Widget _buildDashboard() {
    final activeScenario = _scenarioStore.activeScenario;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 25),
          _buildConnectionAndWeather(),
          const SizedBox(height: 24),
          _buildHourlySolarForecast(),
          const SizedBox(height: 16),
          _buildDailyEnergyOutlook(),
          const SizedBox(height: 16),
          _buildScenarioRecommendation(),
          const SizedBox(height: 28),
          _buildEnergyOverview(),
          const SizedBox(height: 28),
          _buildDistribution(),
          const SizedBox(height: 28),
          _buildScenario(activeScenario),
          const SizedBox(height: 28),
          _buildSystemStatus(_store.runningCount, _store.totalCount),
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
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 600) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildConnectionStatus(),
              const SizedBox(height: 12),
              _buildWeather(),
            ],
          );
        }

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
      },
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
              Flexible(
                child: Text(
                  'Supabase',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: forestGreen,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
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

  // CURRENT WEATHER

  Widget _buildWeather() {
    final weather = _weatherOverview?.current;

    final weatherIcon = weather == null
        ? Icons.cloud_outlined
        : _weatherIconForCode(weather.weatherCode);

    final weatherColor = weather == null
        ? charcoal
        : _weatherColorForCode(weather.weatherCode);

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
              if (weather != null)
                Text(
                  '${weather.temperature.round()}°C',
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
          if (weather != null)
            Text(
              weather.condition,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: charcoal, fontSize: 11),
            )
          else
            Text(
              _isLoadingWeather
                  ? 'Getting weather...'
                  : _weatherError ?? 'Weather unavailable',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: charcoal, fontSize: 10),
            ),
          if (weather == null && !_isLoadingWeather)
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

  // HOURLY SOLAR FORECAST

  Widget _buildHourlySolarForecast() {
    final hourly = (_weatherOverview?.hourly ?? []).where((hour) {
      return hour.time.hour >= 6 && hour.time.hour <= 18;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading("Today's Solar Forecast"),
        const SizedBox(height: 5),
        const Text(
          'Expected sunlight intensity throughout the day',
          style: TextStyle(color: charcoal, fontSize: 12),
        ),
        const SizedBox(height: 12),
        if (_isLoadingWeather && hourly.isEmpty)
          _loadingPanel('Loading hourly forecast...')
        else if (hourly.isEmpty)
          _emptyPanel(
            'Hourly solar forecast is unavailable.',
            onRetry: _loadWeather,
          )
        else
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: forestGreen,
              borderRadius: BorderRadius.circular(12),
            ),
            child: SizedBox(
              height: 125,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                scrollDirection: Axis.horizontal,
                itemCount: hourly.length,
                separatorBuilder: (_, _) => const SizedBox(width: 18),
                itemBuilder: (context, index) {
                  return _buildHourlyItem(hourly[index]);
                },
              ),
            ),
          ),
        const SizedBox(height: 7),
        const Text(
          'W/m² measures sunlight intensity, not electricity produced by your panels.',
          style: TextStyle(color: charcoal, fontSize: 10, height: 1.4),
        ),
      ],
    );
  }

  Widget _buildHourlyItem(HourlyWeatherForecast hour) {
    final radiation = hour.shortwaveRadiation;
    final outlook = _solarLevel(radiation);

    final iconColor = hour.weatherCode == 0
        ? const Color(0xFFFFD166)
        : ([
                51,
                53,
                55,
                56,
                57,
                61,
                63,
                65,
                66,
                67,
                80,
                81,
                82,
                95,
                96,
                99,
              ].contains(hour.weatherCode)
              ? const Color(0xFFB8D5E8)
              : const Color(0xFFE0E8DF));

    return SizedBox(
      width: 78,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            _formatHour(hour.time),
            style: const TextStyle(
              color: Color(0xFFE0E8DF),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          Icon(
            _weatherIconForCode(hour.weatherCode),
            color: iconColor,
            size: 27,
          ),
          Text(
            '${hour.temperature.round()}°',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            radiation == null ? '-- W/m²' : '${radiation.round()} W/m²',
            style: const TextStyle(
              color: Color(0xFFE5D2A6),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            outlook,
            style: const TextStyle(color: Color(0xFFE0E8DF), fontSize: 10),
          ),
        ],
      ),
    );
  }

  String _solarLevel(double? radiation) {
    if (radiation == null) return 'Unknown';
    if (radiation >= 500) return 'High';
    if (radiation >= 200) return 'Moderate';
    return 'Low';
  }

  String _formatHour(DateTime time) {
    final hour = time.hour;
    final suffix = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;

    return '$displayHour $suffix';
  }

  // DAILY ENERGY OUTLOOK

  Widget _buildDailyEnergyOutlook() {
    final hourly = _weatherOverview?.hourly ?? [];

    final daytime = hourly.where((hour) {
      return hour.time.hour >= 6 &&
          hour.time.hour <= 18 &&
          hour.shortwaveRadiation != null;
    }).toList();

    String summary;

    if (daytime.isEmpty) {
      summary = "Today's solar outlook is currently unavailable.";
    } else {
      final high = daytime
          .where((hour) => hour.shortwaveRadiation! >= 500)
          .length;

      final moderate = daytime
          .where(
            (hour) =>
                hour.shortwaveRadiation! >= 200 &&
                hour.shortwaveRadiation! < 500,
          )
          .length;

      final low = daytime
          .where((hour) => hour.shortwaveRadiation! < 200)
          .length;

      if (high >= 3) {
        summary = 'Good sunlight is expected during several hours today.';
      } else if (high + moderate > low) {
        summary = 'Moderate sunlight is expected during the day.';
      } else {
        summary = 'Limited sunlight is expected during the day.';
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading("Today's Energy Outlook"),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: _sectionDecoration(),
          child: Text(
            summary,
            style: const TextStyle(
              color: forestGreen,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }

  // SCENARIO RECOMMENDATION

  Widget _buildScenarioRecommendation() {
    final recommendation = _energyPlanRecommendation;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading('Which Scenario Should I Use Today?'),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: _sectionDecoration(),
          child: _latestReadings == null
              ? _recommendationMessage(
                  'Waiting for energy readings from Supabase.',
                )
              : recommendation == null && _isLoadingEnergyPlan
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(8),
                    child: CircularProgressIndicator(
                      color: forestGreen,
                      strokeWidth: 2,
                    ),
                  ),
                )
              : recommendation == null
              ? _recommendationMessage(
                  'A scenario recommendation is currently unavailable.',
                  action: TextButton(
                    onPressed: () => _refreshEnergyPlan(),
                    child: const Text('Try again'),
                  ),
                )
              : _buildRecommendationContent(
                  recommendation,
                  isUpdating: _isLoadingEnergyPlan,
                ),
        ),
      ],
    );
  }

  Widget _buildRecommendationContent(
    EnergyPlanRecommendation recommendation, {
    bool isUpdating = false,
  }) {
    final scenario = recommendation.recommendedScenario;

    final actionLabel = scenario != null
        ? 'Review scenarios'
        : recommendation.suggestNewScenario
        ? 'Create a scenario'
        : 'Add appliances';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          recommendation.title,
          style: const TextStyle(
            color: forestGreen,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          recommendation.reason,
          style: const TextStyle(color: charcoal, fontSize: 12, height: 1.4),
        ),
        if (!_scenarioStore.hasActiveScenario) ...[
          const SizedBox(height: 8),
          const Text(
            'No scenario is currently active.',
            style: TextStyle(
              color: charcoal,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        if (scenario != null) ...[
          const SizedBox(height: 8),
          Text(
            'Suggested: ${scenario.name}',
            style: const TextStyle(
              color: forestGreen,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        if (isUpdating) ...[
          const SizedBox(height: 8),
          const Row(
            children: [
              SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(
                  strokeWidth: 1.5,
                  color: forestGreen,
                ),
              ),
              SizedBox(width: 7),
              Text(
                'Updating recommendation...',
                style: TextStyle(color: charcoal, fontSize: 10),
              ),
            ],
          ),
        ],
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () {
              setState(() {
                _selectedIndex = 2;
              });
            },
            child: Text(
              actionLabel,
              style: const TextStyle(
                color: forestGreen,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const Text(
          'This is a suggestion only. Nothing is saved or activated automatically.',
          style: TextStyle(color: charcoal, fontSize: 10, height: 1.4),
        ),
      ],
    );
  }

  Widget _recommendationMessage(String message, {Widget? action}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          message,
          style: const TextStyle(color: charcoal, fontSize: 12, height: 1.4),
        ),
        if (action != null) action,
      ],
    );
  }

  // WEATHER ICONS

  IconData _weatherIconForCode(int code) {
    if (code == 0) return Icons.wb_sunny_outlined;

    if ([1, 2].contains(code)) {
      return Icons.cloud_queue_outlined;
    }

    if ([3, 45, 48].contains(code)) {
      return Icons.cloud_outlined;
    }

    if ([51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82].contains(code)) {
      return Icons.water_drop_outlined;
    }

    if ([71, 73, 75, 77, 85, 86].contains(code)) {
      return Icons.ac_unit_outlined;
    }

    if ([95, 96, 99].contains(code)) {
      return Icons.thunderstorm_outlined;
    }

    return Icons.cloud_outlined;
  }

  Color _weatherColorForCode(int code) {
    if (code == 0) return gold;

    if ([95, 96, 99].contains(code)) {
      return charcoal;
    }

    if ([51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82].contains(code)) {
      return const Color(0xFF6C91A5);
    }

    return forestGreen;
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

  // SHARED WIDGETS

  Widget _loadingPanel(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: _sectionDecoration(),
      child: Column(
        children: [
          const CircularProgressIndicator(color: forestGreen, strokeWidth: 2),
          const SizedBox(height: 10),
          Text(message, style: const TextStyle(color: charcoal, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _emptyPanel(String message, {VoidCallback? onRetry}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _sectionDecoration(),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: charcoal,
                fontSize: 11,
                height: 1.4,
              ),
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: const Text(
                'Retry',
                style: TextStyle(
                  color: forestGreen,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }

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
