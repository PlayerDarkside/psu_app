import 'package:flutter/material.dart';

import '../models/user.dart';
import 'announcement_screen.dart';
import 'profile_screen.dart';
import 'settings_screen.dart';

class TeacherHomeScreen extends StatelessWidget {
  final User user;

  const TeacherHomeScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Преподаватель: ${user.name}'),
        actions: [
          IconButton(
            tooltip: 'Настройки',
            icon: const Icon(Icons.settings_rounded),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _TeacherCard(
            icon: Icons.schedule,
            title: 'Моё расписание',
            subtitle: 'Просмотр расписания преподавателя',
            onTap: () {
              // Позже здесь будет переход к расписанию преподавателя.
            },
          ),
          _TeacherCard(
            icon: Icons.groups,
            title: 'Мои группы',
            subtitle: 'Группы и студенты',
            onTap: () {
              // Позже здесь будет переход к списку групп.
            },
          ),
          _TeacherCard(
            icon: Icons.grade,
            title: 'Оценки',
            subtitle: 'Выставление и просмотр оценок',
            onTap: () {
              // Позже здесь будет переход к журналу оценок.
            },
          ),
          _TeacherCard(
            icon: Icons.campaign,
            title: 'Объявления',
            subtitle: 'Публикация объявлений для студентов',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AnnouncementScreen(user: user),
                ),
              );
            },
          ),
          _TeacherCard(
            icon: Icons.person,
            title: 'Профиль',
            subtitle: user.email,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ProfileScreen(user: user)),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TeacherCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _TeacherCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: ListTile(
        contentPadding: const EdgeInsets.all(18),
        leading: CircleAvatar(
          backgroundColor: colorScheme.primary.withValues(alpha: 0.15),
          child: Icon(icon, color: colorScheme.primary),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(subtitle),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
