import 'package:flutter/material.dart';

class NotificationModel {
  final int id;
  final int userId;
  final String title;
  final String description;
  final DateTime date;
  final String type;
  final String? referenceId;
  final IconData icon;
  final bool isRead;

  NotificationModel({
    this.id = 0,
    this.userId = 0,
    required this.title,
    required this.description,
    required this.date,
    this.type = '',
    this.referenceId,
    this.icon = Icons.notifications,
    this.isRead = false,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    final type = json['type']?.toString() ?? '';
    return NotificationModel(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      userId: json['userId'] is int
          ? json['userId'] as int
          : int.tryParse(json['userId']?.toString() ?? '') ?? 0,
      title: json['title']?.toString() ?? '',
      description: json['body']?.toString() ?? '',
      date:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      type: type,
      referenceId: json['referenceId']?.toString(),
      icon: _iconForType(type),
      isRead: json['read'] == true || json['isRead'] == true,
    );
  }

  NotificationModel copyWith({bool? isRead}) {
    return NotificationModel(
      id: id,
      userId: userId,
      title: title,
      description: description,
      date: date,
      type: type,
      referenceId: referenceId,
      icon: icon,
      isRead: isRead ?? this.isRead,
    );
  }

  static IconData _iconForType(String type) {
    switch (type) {
      case 'announcement':
        return Icons.campaign_rounded;
      case 'forum_comment':
        return Icons.forum_rounded;
      case 'forum_moderation':
      case 'forum_report':
        return Icons.fact_check_rounded;
      case 'support_chat':
        return Icons.support_agent_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }
}
