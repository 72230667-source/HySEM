import 'package:flutter/material.dart';

import 'notification_store.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const Color navy = Color(0xFF17365D);
  static const Color teal = Color(0xFF0D9488);
  static const Color background = Color(0xFFF7F9FC);

  final NotificationStore _store = NotificationStore.instance;

  String selectedFilter = 'All';

  List<NotificationItem> get filteredNotifications {
    if (selectedFilter == 'Unread') {
      return _store.notifications.where((item) => !item.isRead).toList();
    }

    return _store.notifications;
  }

  void markAllAsRead() {
    _store.markAllAsRead();
  }

  void markAsRead(NotificationItem item) {
    _store.markAsRead(item.id);
  }

  void removeNotification(NotificationItem item) {
    _store.removeNotification(item.id);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, child) {
        final unreadCount = _store.unreadCount;
        final items = filteredNotifications;

        return Scaffold(
          backgroundColor: background,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            foregroundColor: navy,
            title: const Text(
              'Notifications',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
            ),
            actions: [
              if (unreadCount > 0)
                TextButton(
                  onPressed: markAllAsRead,
                  child: const Text(
                    'Mark all read',
                    style: TextStyle(color: teal, fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
          body: Column(
            children: [
              // UNREAD NOTIFICATIONS SUMMARY
              Container(
                width: double.infinity,
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                child: Text(
                  unreadCount == 0
                      ? 'You are all caught up.'
                      : 'You have $unreadCount unread notifications.',
                  style: const TextStyle(color: Colors.blueGrey, fontSize: 15),
                ),
              ),

              // FILTERS
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
                child: Row(
                  children: [
                    _filterButton('All'),
                    const SizedBox(width: 10),
                    _filterButton('Unread'),
                  ],
                ),
              ),

              // NOTIFICATION LIST
              Expanded(
                child: items.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return _notificationCard(item);
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  // FILTER BUTTON

  Widget _filterButton(String filter) {
    final selected = selectedFilter == filter;

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedFilter = filter;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? navy : Colors.white,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: selected ? navy : const Color(0xFFE5EAF0)),
        ),
        child: Text(
          filter,
          style: TextStyle(
            color: selected ? Colors.white : navy,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  // NOTIFICATION CARD

  Widget _notificationCard(NotificationItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: item.isRead
              ? const Color(0xFFE5EAF0)
              : teal.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 45,
            height: 45,
            decoration: BoxDecoration(
              color: item.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(item.icon, color: item.color, size: 25),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: const TextStyle(
                          color: navy,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (!item.isRead)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: teal,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 6),

                Text(
                  item.message,
                  style: const TextStyle(
                    color: Colors.blueGrey,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),

                const SizedBox(height: 10),

                Row(
                  children: [
                    Text(
                      item.type,
                      style: TextStyle(
                        color: item.color,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      item.time,
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                Row(
                  children: [
                    if (!item.isRead)
                      TextButton(
                        onPressed: () => markAsRead(item),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 30),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Mark as read',
                          style: TextStyle(color: teal, fontSize: 13),
                        ),
                      )
                    else
                      const Text(
                        'Read',
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      ),

                    const Spacer(),

                    IconButton(
                      onPressed: () => removeNotification(item),
                      icon: const Icon(
                        Icons.close,
                        size: 19,
                        color: Colors.blueGrey,
                      ),
                      tooltip: 'Dismiss notification',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // EMPTY STATE

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_none_rounded,
            size: 65,
            color: Colors.blueGrey.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 15),
          const Text(
            'No notifications',
            style: TextStyle(
              color: navy,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'You have no notifications in this section.',
            style: TextStyle(color: Colors.blueGrey, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
