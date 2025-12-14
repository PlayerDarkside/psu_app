import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/notification_model.dart';
import '../services/notification_service.dart'; 

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late Future<List<NotificationModel>> notificationsFuture;
  List<NotificationModel> notifications = [];

  @override
  void initState() {
    super.initState();
    notificationsFuture = NotificationService.fetchNotifications();
    notificationsFuture.then((value) => notifications = value);
  }

  void _markAsRead(int index) {
    setState(() {
      notifications[index] = notifications[index].copyWith(isRead: true);
    });
  }

  void _clearAll() {
    setState(() {
      notifications.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Уведомления'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_forever),
            onPressed: _clearAll,
            tooltip: 'Очистить все',
          ),
        ],
      ),
      body: FutureBuilder<List<NotificationModel>>(
        future: notificationsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(child: Text('Ошибка загрузки уведомлений'));
          }

          final items = notifications.isNotEmpty ? notifications : snapshot.data ?? [];

          if (items.isEmpty) {
            return const Center(child: Text('Нет уведомлений'));
          }

          // Сортировка по дате, новые сверху
          items.sort((a, b) => b.date.compareTo(a.date));

          return ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final notif = items[index];
              final formattedDate = DateFormat('dd.MM.yyyy HH:mm').format(notif.date);

              return Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 2,
                margin: const EdgeInsets.symmetric(vertical: 6),
                child: ListTile(
                  leading: Icon(notif.icon, color: notif.isRead ? Colors.grey : Colors.blue),
                  title: Text(
                    notif.title,
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: notif.isRead ? Colors.grey : Colors.black),
                  ),
                  subtitle: Text(
                    '${notif.description}\n$formattedDate',
                    style: TextStyle(color: notif.isRead ? Colors.grey : Colors.black87),
                  ),
                  isThreeLine: true,
                  trailing: notif.isRead
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.done),
                          onPressed: () => _markAsRead(index),
                          tooltip: 'Отметить как прочитанное',
                        ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
