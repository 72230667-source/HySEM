import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/energy_management_result.dart';
import '../models/energy_readings.dart';
import '../models/energy_system_config.dart';
import '../models/appliance_recommendation.dart';
import '../services/energy_calculator.dart';
import '../services/appliance_controller.dart';

class NotificationItem {
  final String id;
  final String title;
  final String message;
  final String time;
  final String type;
  final IconData icon;
  final Color color;
  bool isRead;

  NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.time,
    required this.type,
    required this.icon,
    required this.color,
    this.isRead = false,
  });
}

class NotificationStore extends ChangeNotifier {
  NotificationStore._();

  static final NotificationStore instance = NotificationStore._();

  final SupabaseClient _supabase = Supabase.instance.client;

  static const String _gridAlertActiveKey = 'grid_alert_active';
  static const String _batteryAlertActiveKey = 'battery_alert_active';
  static const String _batteryWarningActiveKey = 'battery_warning_active';

  static const String _applianceRecommendationKey = 'appliance_recommendation';

  final List<NotificationItem> notifications = [];

  String? _initializedUserId;
  bool _isInitializing = false;

  bool _gridAlertActive = false;
  bool _batteryAlertActive = false;
  bool _batteryWarningActive = false;

  int get unreadCount =>
      notifications.where((notification) => !notification.isRead).length;

  // LOAD NOTIFICATIONS FOR THE CURRENT USER

  Future<void> initialize() async {
    final user = _supabase.auth.currentUser;

    if (user == null) return;
    if (_initializedUserId == user.id) return;
    if (_isInitializing) return;

    _isInitializing = true;

    try {
      final preferences = await SharedPreferences.getInstance();

      _gridAlertActive =
          preferences.getBool('${_gridAlertActiveKey}_${user.id}') ?? false;

      _batteryAlertActive =
          preferences.getBool('${_batteryAlertActiveKey}_${user.id}') ?? false;

      _batteryWarningActive =
          preferences.getBool('${_batteryWarningActiveKey}_${user.id}') ??
          false;

      final data = await _supabase
          .from('notifications')
          .select()
          .eq('user_id', user.id)
          .eq('is_dismissed', false)
          .order('created_at', ascending: false);

      notifications
        ..clear()
        ..addAll(data.map((row) => _mapNotification(row)));

      _initializedUserId = user.id;

      notifyListeners();
    } catch (error) {
      debugPrint('Could not load notifications: $error');
    } finally {
      _isInitializing = false;
    }
  }

  // CONVERT DATABASE ROW INTO NOTIFICATION ITEM

  NotificationItem _mapNotification(Map<String, dynamic> data) {
    final type = data['type'] as String;
    final title = data['title'] as String;

    final createdAt = DateTime.parse(data['created_at'] as String).toLocal();

    return NotificationItem(
      id: data['id'].toString(),
      title: title,
      message: data['message'] as String,
      time: _formatTime(createdAt),
      type: type,
      icon: _getNotificationIcon(type, title),
      color: _getNotificationColor(type),
      isRead: data['is_read'] as bool? ?? false,
    );
  }

  String _formatTime(DateTime dateTime) {
    final difference = DateTime.now().difference(dateTime);

    if (difference.inSeconds < 60) return 'Just now';

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} minutes ago';
    }

    if (difference.inHours < 24) {
      return '${difference.inHours} hours ago';
    }

    if (difference.inDays < 2) return 'Yesterday';

    return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }

  IconData _getNotificationIcon(String type, String title) {
    if (title.toLowerCase().contains('battery')) {
      return Icons.battery_alert;
    }

    if (title.toLowerCase().contains('grid')) {
      return Icons.electrical_services;
    }

    if (title.toLowerCase().contains('consumption')) {
      return Icons.bolt;
    }

    if (title.toLowerCase().contains('device')) {
      return Icons.wifi_off;
    }

    if (type.toLowerCase().contains('recommendation')) {
      return Icons.lightbulb_outline;
    }

    return Icons.notifications_outlined;
  }

  Color _getNotificationColor(String type) {
    switch (type.toLowerCase()) {
      case 'battery alert':
      case 'device alert':
      case 'energy alert':
        return Colors.orange;

      case 'energy recommendation':
      case 'recommendation':
        return const Color(0xFF0D9488);

      case 'system update':
        return Colors.blue;

      default:
        return Colors.grey;
    }
  }

  // SAVE NOTIFICATION AND OPTIONALLY SEND PUSH

  Future<void> _addNotification(
    NotificationItem notification, {
    bool sendPush = false,
    String? readingId,
    String? notificationKey,
  }) async {
    final user = _supabase.auth.currentUser;

    if (user == null) return;

    try {
      final data = await _supabase
          .from('notifications')
          .insert({
            'user_id': user.id,
            'title': notification.title,
            'message': notification.message,
            'type': notification.type,
          })
          .select()
          .single();

      notifications.insert(0, _mapNotification(data));

      notifyListeners();

      if (sendPush) {
        if (readingId == null || notificationKey == null) {
          debugPrint(
            'Push skipped: reading ID or notification key is missing.',
          );
        } else {
          await _sendPushNotification(
            title: notification.title,
            message: notification.message,
            readingId: readingId,
            notificationKey: notificationKey,
          );
        }
      }
    } catch (error) {
      debugPrint('Could not save notification: $error');
    }
  }

  // SEND FIREBASE PUSH THROUGH SUPABASE EDGE FUNCTION

  Future<void> _sendPushNotification({
    required String title,
    required String message,
    required String readingId,
    required String notificationKey,
  }) async {
    try {
      final response = await _supabase.functions.invoke(
        'send-push-notification',
        body: {
          'title': title,
          'body': message,
          'reading_id': readingId,
          'notification_key': notificationKey,
        },
      );

      debugPrint('Push notification response: ${response.data}');
    } catch (error) {
      debugPrint('Could not send push notification: $error');
    }
  }

  // GENERATE AUTOMATIC ENERGY NOTIFICATIONS

  Future<void> evaluateEnergyNotifications({
    required EnergyManagementResult energyResult,
    required ApplianceControlDecision applianceDecision,
    required EnergyReadings readings,
    required EnergySystemConfig config,
    required String readingId,
    double? batteryReservePercentage,
  }) async {
    await initialize();

    final user = _supabase.auth.currentUser;

    if (user == null || _initializedUserId != user.id) {
      return;
    }

    try {
      final preferences = await SharedPreferences.getInstance();

      final settingsData = await _supabase
          .from('user_settings')
          .select(
            'battery_warning, low_battery_notifications, '
            'energy_notifications, device_notifications',
          )
          .eq('user_id', user.id)
          .maybeSingle();

      final settings = settingsData ?? <String, dynamic>{};

      final energyNotificationsEnabled =
          settings['energy_notifications'] as bool? ?? true;

      final lowBatteryNotificationsEnabled =
          settings['low_battery_notifications'] as bool? ?? true;

      final batteryWarning =
          (settings['battery_warning'] as num?)?.toDouble() ?? 30.0;

      final gridKey = '${_gridAlertActiveKey}_${user.id}';
      final batteryKey = '${_batteryAlertActiveKey}_${user.id}';
      final warningKey = '${_batteryWarningActiveKey}_${user.id}';

      // 1. GRID AVAILABILITY

      final gridUnavailable = config.hasPublicGrid && !readings.gridAvailable;

      if (gridUnavailable && !_gridAlertActive) {
        _gridAlertActive = true;
        await preferences.setBool(gridKey, true);

        if (energyNotificationsEnabled) {
          await _addNotification(
            NotificationItem(
              id: '',
              title: 'Public Grid Unavailable',
              message:
                  'The public grid is unavailable. Your household is relying on its alternative energy sources.',
              time: 'Just now',
              type: 'Energy Alert',
              icon: Icons.electrical_services,
              color: Colors.orange,
            ),
            sendPush: true,
            readingId: readingId,
            notificationKey: 'grid_unavailable',
          );
        }
      } else if (!gridUnavailable && _gridAlertActive) {
        _gridAlertActive = false;
        await preferences.setBool(gridKey, false);

        if (energyNotificationsEnabled) {
          await _addNotification(
            NotificationItem(
              id: '',
              title: 'Public Grid Restored',
              message: 'The public electricity grid is available again.',
              time: 'Just now',
              type: 'System Update',
              icon: Icons.electrical_services,
              color: Colors.blue,
            ),
            sendPush: true,
            readingId: readingId,
            notificationKey: 'grid_restored',
          );
        }
      }

      // 2. BATTERY PERCENTAGE

      final batteryPercentage = EnergyCalculator.calculateBatteryPercentage(
        currentVoltage: readings.batteryVoltage,
        config: config,
      );

      if (batteryPercentage == null) {
        _batteryWarningActive = false;
        _batteryAlertActive = false;

        await preferences.setBool(warningKey, false);
        await preferences.setBool(batteryKey, false);

        return;
      }

      // 3. LOW BATTERY WARNING

      final batteryWarningReached = batteryPercentage <= batteryWarning;

      if (batteryWarningReached && !_batteryWarningActive) {
        _batteryWarningActive = true;
        await preferences.setBool(warningKey, true);

        if (lowBatteryNotificationsEnabled) {
          await _addNotification(
            NotificationItem(
              id: '',
              title: 'Low Battery Warning',
              message:
                  'Your battery level is ${batteryPercentage.toStringAsFixed(1)}%. Consider reducing household energy consumption.',
              time: 'Just now',
              type: 'Battery Alert',
              icon: Icons.battery_alert,
              color: Colors.orange,
            ),
            sendPush: true,
            readingId: readingId,
            notificationKey: 'low_battery_warning',
          );
        }
      } else if (!batteryWarningReached && _batteryWarningActive) {
        _batteryWarningActive = false;
        await preferences.setBool(warningKey, false);
      }

      // 4. BATTERY RESERVE REACHED

      final effectiveReserve =
          batteryReservePercentage ?? await _getBatteryReservePercentage();

      final batteryReserveReached =
          energyResult.prioritizeCriticalAppliances &&
          batteryPercentage <= effectiveReserve;

      if (batteryReserveReached && !_batteryAlertActive) {
        _batteryAlertActive = true;
        await preferences.setBool(batteryKey, true);

        if (lowBatteryNotificationsEnabled) {
          final applianceNames = applianceDecision.appliancesToTurnOff
              .map((appliance) => appliance.name)
              .join(', ');

          final recommendation = applianceNames.isEmpty
              ? 'Your battery has reached its reserve. Please review your energy consumption.'
              : 'Your battery has reached its reserve. Consider turning off: $applianceNames.';

          await _addNotification(
            NotificationItem(
              id: '',
              title: 'Battery Reserve Reached',
              message: recommendation,
              time: 'Just now',
              type: 'Energy Recommendation',
              icon: Icons.battery_alert,
              color: Colors.orange,
            ),
            sendPush: true,
            readingId: readingId,
            notificationKey: 'battery_reserve_reached',
          );
        }
      } else if (!batteryReserveReached && _batteryAlertActive) {
        _batteryAlertActive = false;
        await preferences.setBool(batteryKey, false);

        if (lowBatteryNotificationsEnabled) {
          await _addNotification(
            NotificationItem(
              id: '',
              title: 'Battery Recovered',
              message:
                  'Your battery is now above its configured reserve level.',
              time: 'Just now',
              type: 'System Update',
              icon: Icons.battery_charging_full,
              color: Colors.blue,
            ),
            sendPush: true,
            readingId: readingId,
            notificationKey: 'battery_recovered',
          );
        }
      }
    } catch (error) {
      debugPrint('Could not evaluate energy notifications: $error');
    }
  }

  // GENERATE APPLIANCE RECOMMENDATIONS

  Future<void> evaluateApplianceRecommendations(
    List<ApplianceRecommendation> recommendations, {
    required String readingId,
  }) async {
    await initialize();

    final user = _supabase.auth.currentUser;

    if (user == null || _initializedUserId != user.id) {
      return;
    }

    try {
      final settingsData = await _supabase
          .from('user_settings')
          .select('energy_notifications')
          .eq('user_id', user.id)
          .maybeSingle();

      final energyNotificationsEnabled =
          settingsData?['energy_notifications'] as bool? ?? true;

      final preferences = await SharedPreferences.getInstance();

      final keyPrefix = '${_applianceRecommendationKey}_${user.id}_';

      // Remove saved states for appliances no longer recommended.
      final currentApplianceIds = recommendations
          .map((item) => item.applianceId)
          .toSet();

      for (final key in preferences.getKeys()) {
        if (!key.startsWith(keyPrefix)) continue;

        final applianceId = key.substring(keyPrefix.length);

        if (!currentApplianceIds.contains(applianceId)) {
          await preferences.remove(key);
        }
      }

      if (!energyNotificationsEnabled) {
        return;
      }

      // Check each appliance recommendation.
      for (final recommendation in recommendations) {
        final key = '$keyPrefix${recommendation.applianceId}';

        final signature =
            '${recommendation.status.name}|${recommendation.reason}';

        final previousSignature = preferences.getString(key);

        // Do not repeat an unchanged recommendation.
        if (previousSignature == signature) {
          continue;
        }

        await _addNotification(
          NotificationItem(
            id: '',
            title: recommendation.title,
            message: recommendation.message,
            time: 'Just now',
            type: 'Energy Recommendation',
            icon: Icons.lightbulb_outline,
            color: const Color(0xFF0D9488),
          ),
          sendPush: true,
          readingId: readingId,
          notificationKey: 'appliance_${recommendation.applianceId}',
        );

        await preferences.setString(key, signature);
      }
    } catch (error) {
      debugPrint('Could not evaluate appliance recommendations: $error');
    }
  }

  // READ THE CONFIGURED BATTERY RESERVE

  Future<double> _getBatteryReservePercentage() async {
    final preferences = await SharedPreferences.getInstance();

    return preferences.getDouble('battery_reserve') ?? 20.0;
  }

  // MARK A NOTIFICATION AS READ

  Future<void> markAsRead(String id) async {
    final user = _supabase.auth.currentUser;

    if (user == null) return;

    final index = notifications.indexWhere((item) => item.id == id);

    if (index == -1 || notifications[index].isRead) return;

    notifications[index].isRead = true;
    notifyListeners();

    try {
      await _supabase
          .from('notifications')
          .update({'is_read': true})
          .eq('id', id)
          .eq('user_id', user.id);
    } catch (error) {
      debugPrint('Could not update notification status: $error');
    }
  }

  // MARK ALL NOTIFICATIONS AS READ

  Future<void> markAllAsRead() async {
    final user = _supabase.auth.currentUser;

    if (user == null) return;

    for (final notification in notifications) {
      notification.isRead = true;
    }

    notifyListeners();

    try {
      await _supabase
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', user.id)
          .eq('is_dismissed', false);
    } catch (error) {
      debugPrint('Could not mark all notifications as read: $error');
    }
  }

  // DISMISS A NOTIFICATION

  Future<void> removeNotification(String id) async {
    final user = _supabase.auth.currentUser;

    if (user == null) return;

    final index = notifications.indexWhere((item) => item.id == id);

    if (index == -1) return;

    final removedItem = notifications.removeAt(index);
    notifyListeners();

    try {
      await _supabase
          .from('notifications')
          .update({'is_dismissed': true})
          .eq('id', id)
          .eq('user_id', user.id);
    } catch (error) {
      notifications.insert(index, removedItem);
      notifyListeners();

      debugPrint('Could not dismiss notification: $error');
    }
  }

  // CLEAR LOCAL DATA WHEN LOGGING OUT

  void clearForLogout() {
    notifications.clear();

    _initializedUserId = null;
    _gridAlertActive = false;
    _batteryAlertActive = false;
    _batteryWarningActive = false;

    notifyListeners();
  }
}
