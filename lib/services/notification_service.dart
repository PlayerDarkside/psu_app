import 'package:flutter/material.dart';

import '../models/notification_model.dart';

class NotificationService {
  static Future<List<NotificationModel>> fetchNotifications() async {
    await Future.delayed(const Duration(seconds: 1));
    return [
      NotificationModel(
        title: 'Напоминание о сдаче отчета',
        description: 'Не забудьте сдать лабораторный отчет до 18:00',
        date: DateTime.now().subtract(const Duration(hours: 1)),
        icon: Icons.assignment,
      ),
      NotificationModel(
        title: 'Новый материал по физике',
        description: 'Добавлены новые лекции и презентации на платформу',
        date: DateTime.now().subtract(const Duration(days: 1)),
        icon: Icons.school,
      ),
      NotificationModel(
        title: 'Профиль успешно обновлен',
        description: 'Вы изменили данные в профиле',
        date: DateTime.now().subtract(const Duration(days: 2)),
        icon: Icons.check_circle,
      ),
    ];
  }
}
