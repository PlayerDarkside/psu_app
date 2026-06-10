import 'package:flutter/material.dart';
import 'package:psu_app/screens/schedule_screens/schedule_menu_screen.dart';

import '../models/user.dart';
import '../services/notification_service.dart';
import 'announcement_screen.dart';
import 'forum_screens/forum_screen.dart';
import 'gradebook_screen.dart';
import 'interest_groups_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'settings_screen.dart';
import 'support_tickets_screen.dart';

class HomeScreen extends StatelessWidget {
  final User user;

  const HomeScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Добро пожаловать',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 16,
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                user.name,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1,
                  children: [
                    _HomeCard(
                      icon: Icons.schedule_rounded,
                      title: 'Расписание',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ScheduleMenuScreen(),
                          ),
                        );
                      },
                    ),
                    _HomeCard(
                      icon: Icons.star_rounded,
                      title: 'Зачётная книжка',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => GradebookScreen(
                            studentId: user.id,
                            studentName: user.name,
                          ),
                        ),
                      ),
                    ),
                    _HomeCard(
                      icon: Icons.campaign_rounded,
                      title: 'Объявления',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AnnouncementScreen(user: user),
                        ),
                      ),
                    ),
                    _HomeCard(
                      icon: Icons.person_rounded,
                      title: 'Профиль',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProfileScreen(user: user),
                        ),
                      ),
                    ),
                    _HomeCard(
                      icon: Icons.forum_rounded,
                      title: 'Форум',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ForumScreen(user: user),
                        ),
                      ),
                    ),
                    _HomeCard(
                      icon: Icons.groups_rounded,
                      title: 'Группы по интересам',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const InterestGroupsScreen(),
                        ),
                      ),
                    ),
                    _SupportHomeCard(user: user),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _HomeBottomNavigationBar(user: user),
    );
  }
}

class _HomeBottomNavigationBar extends StatelessWidget {
  final User user;

  const _HomeBottomNavigationBar({required this.user});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.bottomNavigationBarTheme.backgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: theme.brightness == Brightness.dark ? 0.24 : 0.06,
            ),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: 0,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Главная',
          ),
          BottomNavigationBarItem(
            icon: _NotificationNavIcon(userId: user.id),
            label: 'Уведомления',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.settings_rounded),
            label: 'Настройки',
          ),
        ],
        onTap: (index) {
          if (index == 1) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => NotificationsScreen(user: user),
              ),
            );
          } else if (index == 2) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            );
          }
        },
      ),
    );
  }
}

class _NotificationNavIcon extends StatelessWidget {
  final int userId;

  const _NotificationNavIcon({required this.userId});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: NotificationService.fetchUserNotifications(userId),
      builder: (context, snapshot) {
        final unread = snapshot.data
                ?.where((notification) => !notification.isRead)
                .length ??
            0;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            const Icon(Icons.notifications_rounded),
            if (unread > 0)
              Positioned(
                right: -8,
                top: -6,
	                child: Container(
	                  height: 18,
	                  constraints: const BoxConstraints(minWidth: 18),
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.error,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    unread > 99 ? '99+' : '$unread',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SupportHomeCard extends StatelessWidget {
  final User user;

  const _SupportHomeCard({required this.user});

  @override
  Widget build(BuildContext context) {
    return _HomeCard(
      icon: Icons.support_agent_rounded,
      title: 'Поддержка',
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => SupportTicketsScreen(user: user)),
      ),
    );
  }
}

class _HomeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _HomeCard({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: theme.cardColor,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.65),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: theme.brightness == Brightness.dark ? 0.18 : 0.04,
                ),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 30, color: colorScheme.primary),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
