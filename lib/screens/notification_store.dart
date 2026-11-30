import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  static const String _readKey = 'read_notification_ids';
  static const String _dismissedKey = 'dismissed_notification_ids';

  bool _initialized = false;

  final List<NotificationItem> notifications = [
    NotificationItem(
      id: 'battery-low',
      title: 'Battery Level is Low',
      message:
          'Your battery level has reached 25%. Consider reducing unnecessary energy consumption.',
      time: '10 minutes ago',
      type: 'Battery Alert',
      icon: Icons.battery_alert,
      color: Colors.orange,
    ),
    NotificationItem(
      id: 'high-consumption',
      title: 'High Energy Consumption',
      message: 'Your household is currently consuming more energy than usual.',
      time: '30 minutes ago',
      type: 'Energy Alert',
      icon: Icons.bolt,
      color: Colors.redAccent,
    ),
    NotificationItem(
      id: 'grid-available',
      title: 'Grid Connection Available',
      message: 'Public grid power is available for your household.',
      time: '1 hour ago',
      type: 'System Update',
      icon: Icons.electrical_services,
      color: Colors.blue,
      isRead: true,
    ),
    NotificationItem(
      id: 'energy-recommendation',
      title: 'Energy Saving Recommendation',
      message:
          'Consider using high-power appliances when solar production is sufficient.',
      time: '2 hours ago',
      type: 'Recommendation',
      icon: Icons.lightbulb_outline,
      color: const Color(0xFF0D9488),
    ),
    NotificationItem(
      id: 'esp32-disconnected',
      title: 'ESP32 Not Connected',
      message: 'Your energy monitoring device is currently disconnected.',
      time: 'Yesterday',
      type: 'Device Alert',
      icon: Icons.wifi_off,
      color: Colors.orange,
      isRead: true,
    ),
  ];

  int get unreadCount =>
      notifications.where((notification) => !notification.isRead).length;

  // LOAD SAVED NOTIFICATION STATUS
  Future<void> initialize() async {
    if (_initialized) return;

    final preferences = await SharedPreferences.getInstance();

    final readIds = preferences.getStringList(_readKey) ?? [];
    final dismissedIds = preferences.getStringList(_dismissedKey) ?? [];

    for (final notification in notifications) {
      if (readIds.contains(notification.id)) {
        notification.isRead = true;
      }
    }

    notifications.removeWhere(
      (notification) => dismissedIds.contains(notification.id),
    );

    _initialized = true;
    notifyListeners();
  }

  // SAVE READ NOTIFICATIONS
  Future<void> _saveReadStatus() async {
    final preferences = await SharedPreferences.getInstance();

    final readIds = notifications
        .where((notification) => notification.isRead)
        .map((notification) => notification.id)
        .toList();

    await preferences.setStringList(_readKey, readIds);
  }

  // SAVE DISMISSED NOTIFICATIONS
  Future<void> _saveDismissedStatus() async {
    final preferences = await SharedPreferences.getInstance();

    final dismissedIds = preferences.getStringList(_dismissedKey) ?? [];

    await preferences.setStringList(_dismissedKey, dismissedIds);
  }

  Future<void> markAsRead(String id) async {
    final index = notifications.indexWhere((item) => item.id == id);

    if (index == -1) return;

    if (!notifications[index].isRead) {
      notifications[index].isRead = true;
      notifyListeners();
      await _saveReadStatus();
    }
  }

  Future<void> markAllAsRead() async {
    for (final notification in notifications) {
      notification.isRead = true;
    }

    notifyListeners();
    await _saveReadStatus();
  }

  Future<void> removeNotification(String id) async {
    final index = notifications.indexWhere((item) => item.id == id);

    if (index == -1) return;

    notifications.removeAt(index);

    final preferences = await SharedPreferences.getInstance();

    final dismissedIds = preferences.getStringList(_dismissedKey) ?? [];

    if (!dismissedIds.contains(id)) {
      dismissedIds.add(id);
    }

    await preferences.setStringList(_dismissedKey, dismissedIds);
    await _saveReadStatus();

    notifyListeners();
  }
}
