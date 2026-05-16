import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/notification_model.dart';
import '../models/user.dart';
import '../services/notification_service.dart';

class NotificationsScreen extends StatefulWidget {
  final User user;

  const NotificationsScreen({super.key, required this.user});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late Future<List<NotificationModel>> notificationsFuture;
  List<NotificationModel> notifications = [];

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  void _loadNotifications() {
    notificationsFuture =
        NotificationService.fetchUserNotifications(widget.user.id).then((
          value,
        ) {
          notifications = value;
          return value;
        });
  }

  Future<void> _refresh() async {
    setState(_loadNotifications);
    await notificationsFuture;
  }

  Future<void> _markAsRead(int index) async {
    final notification = notifications[index];
    setState(() {
      notifications[index] = notification.copyWith(isRead: true);
    });

    try {
      await NotificationService.markNotificationAsRead(
        notificationId: notification.id,
        userId: widget.user.id,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        notifications[index] = notification;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось отметить уведомление')),
      );
    }
  }

  Future<void> _clearAll() async {
    final previous = List<NotificationModel>.of(notifications);
    setState(() {
      notifications.clear();
    });

    try {
      await NotificationService.clearUserNotifications(widget.user.id);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        notifications = previous;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось очистить уведомления')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Уведомления'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_forever_rounded),
            onPressed: notifications.isEmpty ? null : _clearAll,
            tooltip: 'Очистить все',
          ),
        ],
      ),
      body: FutureBuilder<List<NotificationModel>>(
        future: notificationsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              notifications.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError && notifications.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Не удалось загрузить уведомления',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            );
          }

          final items = List<NotificationModel>.of(notifications)
            ..sort((a, b) => b.date.compareTo(a.date));

          if (items.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                children: const [
                  SizedBox(height: 220),
                  Center(child: Text('Нет уведомлений')),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final notification = items[index];
                final originalIndex = notifications.indexWhere(
                  (item) => item.id == notification.id,
                );
                final formattedDate = DateFormat(
                  'dd.MM.yyyy HH:mm',
                ).format(notification.date);

                return Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: notification.isRead ? 0 : 2,
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  child: ListTile(
                    leading: Icon(
                      notification.icon,
                      color: notification.isRead
                          ? theme.colorScheme.onSurfaceVariant
                          : theme.colorScheme.primary,
                    ),
                    title: Text(
                      notification.title,
                      style: TextStyle(
                        fontWeight: notification.isRead
                            ? FontWeight.w500
                            : FontWeight.w800,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '${notification.description}\n$formattedDate',
                      ),
                    ),
                    isThreeLine: true,
                    trailing: notification.isRead || originalIndex < 0
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.done_rounded),
                            onPressed: () => _markAsRead(originalIndex),
                            tooltip: 'Отметить как прочитанное',
                          ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
