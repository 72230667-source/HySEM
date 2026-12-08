import 'package:flutter/material.dart';
import 'notification_store.dart';

// HySEM color palette
const Color _forestGreen = Color(0xFF183D32);
const Color _gold = Color(0xFFB89A58);
const Color _background = Color(0xFFF6F3EA);
const Color _cardColor = Color(0xFFFAF8F1);
const Color _charcoal = Color(0xFF536057);
const Color _borderColor = Color(0xFFE5DDCA);

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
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
          backgroundColor: _background,
          appBar: AppBar(
            backgroundColor: _background,
            elevation: 0,
            foregroundColor: _forestGreen,
            title: const Text(
              'Notifications',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 23,
                color: _forestGreen,
              ),
            ),
            actions: [
              if (unreadCount > 0)
                TextButton(
                  onPressed: markAllAsRead,
                  child: const Text(
                    'Mark all read',
                    style: TextStyle(
                      color: _forestGreen,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
            ],
          ),
          body: Column(
            children: [
              // Unread summary
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(18, 8, 18, 0),
                padding: const EdgeInsets.all(17),
                decoration: BoxDecoration(
                  color: _cardColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      unreadCount == 0
                          ? 'You are all caught up'
                          : '$unreadCount unread ${unreadCount == 1 ? 'notification' : 'notifications'}',
                      style: const TextStyle(
                        color: _forestGreen,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Stay updated on your home energy system.',
                      style: TextStyle(color: _charcoal, fontSize: 13),
                    ),
                  ],
                ),
              ),

              // Filters
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 12),
                child: Row(
                  children: [
                    _filterButton('All'),
                    const SizedBox(width: 10),
                    _filterButton('Unread'),
                  ],
                ),
              ),

              // Section heading
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 5, 20, 10),
                child: Row(
                  children: [
                    const Text(
                      'Recent activity',
                      style: TextStyle(
                        color: _forestGreen,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${items.length} ${items.length == 1 ? 'item' : 'items'}',
                      style: const TextStyle(color: _charcoal, fontSize: 12),
                    ),
                  ],
                ),
              ),

              // Notification list
              Expanded(
                child: items.isEmpty
                    ? _buildEmptyState()
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          return _notificationCard(items[index]);
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Filter buttons
  Widget _filterButton(String filter) {
    final selected = selectedFilter == filter;

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedFilter = filter;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 23, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? _forestGreen : _cardColor,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: selected ? _forestGreen : _borderColor),
        ),
        child: Text(
          filter,
          style: TextStyle(
            color: selected ? Colors.white : _forestGreen,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  // Notification card
  Widget _notificationCard(NotificationItem item) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 15, 12, 12),
      decoration: BoxDecoration(
        color: item.isRead ? _cardColor : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: item.isRead
              ? _borderColor
              : _forestGreen.withValues(alpha: 0.35),
          width: item.isRead ? 1 : 1.3,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  item.title,
                  style: TextStyle(
                    color: _forestGreen,
                    fontSize: 15,
                    fontWeight: item.isRead ? FontWeight.w500 : FontWeight.bold,
                  ),
                ),
              ),
              if (!item.isRead) ...[
                const SizedBox(width: 8),
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(top: 6),
                  decoration: const BoxDecoration(
                    color: _gold,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
              const SizedBox(width: 10),
              IconButton(
                onPressed: () => removeNotification(item),
                icon: const Icon(Icons.close, size: 18, color: _charcoal),
                tooltip: 'Dismiss notification',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              ),
            ],
          ),

          const SizedBox(height: 7),

          Text(
            item.message,
            style: const TextStyle(color: _charcoal, fontSize: 13, height: 1.5),
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Text(
                item.type,
                style: const TextStyle(
                  color: _gold,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 10),
              const Text('•', style: TextStyle(color: _borderColor)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.time,
                  style: const TextStyle(color: _charcoal, fontSize: 12),
                ),
              ),
              if (!item.isRead)
                TextButton(
                  onPressed: () => markAsRead(item),
                  style: TextButton.styleFrom(
                    foregroundColor: _forestGreen,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Mark as read',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                )
              else
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    'Read',
                    style: TextStyle(color: _charcoal, fontSize: 12),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // Empty state
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'No notifications',
              style: TextStyle(
                color: _forestGreen,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              selectedFilter == 'Unread'
                  ? 'You have no unread notifications.'
                  : 'Your notifications will appear here.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: _charcoal, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}
