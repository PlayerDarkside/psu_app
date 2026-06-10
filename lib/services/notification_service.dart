import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/notification_model.dart';
import 'api_service.dart';

class NotificationService {
  static const String forumRepliesChannelId = 'forum_replies_v1';
  static const String lessonRemindersChannelId = 'lesson_reminders_v2';

  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static Future<void> init({bool requestPermissions = true}) async {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Europe/Moscow'));

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const settings = InitializationSettings(android: androidSettings);

    await _localNotifications.initialize(settings);

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (requestPermissions) {
      await androidPlugin?.requestNotificationsPermission();
      await androidPlugin?.requestExactAlarmsPermission();
    }
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        forumRepliesChannelId,
        'Forum replies',
        description: 'Forum reply push notifications',
        importance: Importance.high,
      ),
    );
  }

  static Future<void> requestPermissions() async {
    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    final notificationsGranted = await androidPlugin
        ?.requestNotificationsPermission();
    debugPrint('Local notification permission granted: $notificationsGranted');

    await androidPlugin?.requestExactAlarmsPermission();
  }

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

  static Future<List<NotificationModel>> fetchUserNotifications(
    int userId,
  ) async {
    final response = await http
        .get(Uri.parse('${ApiService.baseUrl}/notifications/user/$userId'))
        .timeout(const Duration(seconds: 8));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Ошибка загрузки уведомлений: ${response.statusCode}');
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) {
      return [];
    }

    return decoded
        .whereType<Map>()
        .map(
          (json) => NotificationModel.fromJson(Map<String, dynamic>.from(json)),
        )
        .toList();
  }

  static Future<void> markNotificationAsRead({
    required int notificationId,
    required int userId,
  }) async {
    final response = await http
        .put(
          Uri.parse(
            '${ApiService.baseUrl}/notifications/$notificationId/read?userId=$userId',
          ),
        )
        .timeout(const Duration(seconds: 8));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Ошибка обновления уведомления: ${response.statusCode}');
    }
  }

  static Future<void> clearUserNotifications(int userId) async {
    final response = await http
        .delete(Uri.parse('${ApiService.baseUrl}/notifications/user/$userId'))
        .timeout(const Duration(seconds: 8));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Ошибка очистки уведомлений: ${response.statusCode}');
    }
  }

  static Future<void> showLessonReminder({
    required String subject,
    required String time,
    required String room,
  }) async {
    final body = '$subject\nВремя: $time\nАудитория: $room';

    final androidDetails = AndroidNotificationDetails(
      lessonRemindersChannelId,
      'Напоминания о парах',
      channelDescription: 'Уведомления перед началом пары',
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(body),
    );

    final details = NotificationDetails(android: androidDetails);

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      'Скоро пара',
      '$subject • $time • ауд. $room',
      details,
    );
  }

  static Future<void> showForumReplyNotification({
    required int threadId,
    required int commentId,
    required String threadTitle,
    required String authorName,
    required String content,
  }) async {
    final title = _forumReplyTitle(
      authorName: authorName,
      threadTitle: threadTitle,
    );
    final body = content;

    final androidDetails = AndroidNotificationDetails(
      forumRepliesChannelId,
      'Ответы в форуме',
      channelDescription: 'Уведомления о новых ответах в ветках форума',
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(body),
    );

    final details = NotificationDetails(android: androidDetails);

    await _localNotifications.show(
      _forumReplyNotificationId(threadId, commentId),
      title,
      body,
      details,
    );
  }

  static Future<void> showRemoteForumNotification(RemoteMessage message) async {
    await showRemotePushNotification(message);
  }

  static Future<void> showRemotePushNotification(RemoteMessage message) async {
    final notification = message.notification;
    final data = message.data;
    if (data['type'] == 'forum_moderation' ||
        data['type'] == 'forum_report' ||
        data['type'] == 'support_chat') {
      await _showRemoteModerationNotification(message);
      return;
    }
    if (data['type'] != 'forum_comment') {
      debugPrint('Skipping non-forum remote notification: $data');
      return;
    }

    final notificationTitle = notification?.title?.trim();
    final notificationBody = notification?.body?.trim();
    final dataTitle = _nonEmptyString(data['title']);
    final dataBody = _nonEmptyString(data['body']);
    final legacyThreadTitle =
        _threadTitleFromLegacyTitle(notificationTitle) ??
        _threadTitleFromLegacyTitle(dataTitle);
    final legacyAuthorName =
        _authorNameFromLegacyBody(notificationBody) ??
        _authorNameFromLegacyBody(dataBody);
    final legacyContent =
        _contentFromLegacyBody(notificationBody) ??
        _contentFromLegacyBody(dataBody);
    final authorName = _nonEmptyString(data['authorName']) ?? legacyAuthorName;
    final threadTitle =
        _nonEmptyString(data['threadTitle']) ??
        _nonEmptyString(data['postTitle']) ??
        legacyThreadTitle;
    final generatedTitle = authorName != null && threadTitle != null
        ? _forumReplyTitle(authorName: authorName, threadTitle: threadTitle)
        : null;
    final content = _nonEmptyString(data['content']) ?? legacyContent;
    final title =
        generatedTitle ??
        notificationTitle ??
        dataTitle ??
        'Новый ответ в форуме';
    final body =
        content ??
        notificationBody ??
        dataBody ??
        'В ветке появился новый ответ';
    final threadId = int.tryParse(data['threadId']?.toString() ?? '') ?? 0;
    final commentId = int.tryParse(data['commentId']?.toString() ?? '') ?? 0;

    final androidDetails = AndroidNotificationDetails(
      forumRepliesChannelId,
      'Ответы в форуме',
      channelDescription: 'Уведомления о новых ответах в ветках форума',
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(body),
    );

    final details = NotificationDetails(android: androidDetails);

    await _localNotifications.show(
      _forumReplyNotificationId(threadId, commentId),
      title,
      body,
      details,
    );
  }

  static Future<void> _showRemoteModerationNotification(
    RemoteMessage message,
  ) async {
    final notification = message.notification;
    final data = message.data;
    final title =
        notification?.title?.trim().isNotEmpty == true
            ? notification!.title!.trim()
            : _nonEmptyString(data['title']) ?? 'Решение по теме форума';
    final body =
        notification?.body?.trim().isNotEmpty == true
            ? notification!.body!.trim()
            : _nonEmptyString(data['body']) ??
                _nonEmptyString(data['reason']) ??
                'Статус темы изменён модератором';
    final referenceNumber =
        int.tryParse(data['ticketId']?.toString() ?? '') ??
        int.tryParse(data['postId']?.toString() ?? '') ??
        0;

    final androidDetails = AndroidNotificationDetails(
      forumRepliesChannelId,
      'Ответы в форуме',
      channelDescription: 'Уведомления форума',
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(body),
    );

    await _localNotifications.show(
      (900000000 + referenceNumber).abs() % 2147483647,
      title,
      body,
      NotificationDetails(android: androidDetails),
    );
  }

  static int _forumReplyNotificationId(int threadId, int commentId) {
    return (threadId * 100000 + commentId).abs() % 2147483647;
  }

  static String _forumReplyTitle({
    required String authorName,
    required String threadTitle,
  }) {
    return 'Пользователь $authorName ответил под вашей веткой: $threadTitle';
  }

  static String? _nonEmptyString(Object? value) {
    final stringValue = value?.toString().trim();
    if (stringValue == null || stringValue.isEmpty) return null;

    return stringValue;
  }

  static String? _threadTitleFromLegacyTitle(String? value) {
    if (value == null) return null;

    const prefixes = ['Новый комментарий:', 'Новый ответ:'];
    for (final prefix in prefixes) {
      if (value.startsWith(prefix)) {
        return _nonEmptyString(value.substring(prefix.length));
      }
    }

    return null;
  }

  static String? _authorNameFromLegacyBody(String? value) {
    if (value == null) return null;

    final separatorIndex = value.indexOf(':');
    if (separatorIndex <= 0) return null;

    return _nonEmptyString(value.substring(0, separatorIndex));
  }

  static String? _contentFromLegacyBody(String? value) {
    if (value == null) return null;

    final separatorIndex = value.indexOf(':');
    if (separatorIndex < 0 || separatorIndex == value.length - 1) return null;

    return _nonEmptyString(value.substring(separatorIndex + 1));
  }

  static Future<void> scheduleLessonReminder({
    required int id,
    required String subject,
    required String time,
    required String room,
    required DateTime lessonDateTime,
    required int minutesBefore,
  }) async {
    final reminderTime = lessonDateTime.subtract(
      Duration(minutes: minutesBefore),
    );

    if (reminderTime.isBefore(DateTime.now())) return;

    final body = '$subject\nВремя: $time\nАудитория: $room';

    final androidDetails = AndroidNotificationDetails(
      lessonRemindersChannelId,
      'Напоминания о парах',
      channelDescription: 'Уведомления перед началом пары',
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(body),
    );

    final details = NotificationDetails(android: androidDetails);

    await _localNotifications.zonedSchedule(
      id,
      'Скоро пара',
      '$subject • $time • ауд. $room',
      tz.TZDateTime.from(reminderTime, tz.local),
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  static Future<void> scheduleTestReminder() async {
    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    final canScheduleExact =
        await androidPlugin?.canScheduleExactNotifications() ?? false;

    debugPrint('CAN SCHEDULE EXACT: $canScheduleExact');

    if (!canScheduleExact) {
      await androidPlugin?.requestExactAlarmsPermission();
      return;
    }

    await _localNotifications.zonedSchedule(
      999999,
      'Тест напоминания',
      'Уведомление должно прийти через 10 секунд',
      tz.TZDateTime.now(tz.local).add(const Duration(seconds: 10)),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'lesson_reminders_v3',
          'Напоминания о парах',
          channelDescription: 'Уведомления перед началом пары',
          importance: Importance.max,
          priority: Priority.max,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );

    final pending = await _localNotifications.pendingNotificationRequests();
    debugPrint('PENDING NOTIFICATIONS: ${pending.length}');
  }
}
