import 'package:flutter/material.dart';

class NotificationModel {
  final String title;
  final String description;
  final DateTime date;
  final IconData icon;
  final bool isRead;

  NotificationModel({
    required this.title,
    required this.description,
    required this.date,
    this.icon = Icons.notifications,
    this.isRead = false,
  });

  NotificationModel copyWith({bool? isRead}) {
    return NotificationModel(
      title: title,
      description: description,
      date: date,
      icon: icon,
      isRead: isRead ?? this.isRead,
    );
  }
}
