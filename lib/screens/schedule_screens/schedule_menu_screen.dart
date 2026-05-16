import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:psu_app/screens/schedule_screens/institutes_schedule_screen.dart';
import 'package:psu_app/services/api_service.dart';

import 'group_screen.dart';

class ScheduleMenuScreen extends StatefulWidget {
  const ScheduleMenuScreen({super.key});

  @override
  State<ScheduleMenuScreen> createState() => _ScheduleMenuScreenState();
}

class _ScheduleMenuScreenState extends State<ScheduleMenuScreen> {
  late Future<ScheduleSyncInfo> _syncInfoFuture;
  bool _isCheckingSchedule = false;

  @override
  void initState() {
    super.initState();
    _syncInfoFuture = ApiService.getScheduleSyncInfo();
  }

  Future<void> _checkScheduleNow() async {
    setState(() => _isCheckingSchedule = true);

    try {
      final syncInfo = await ApiService.syncScheduleNow();
      if (!mounted) return;

      setState(() {
        _syncInfoFuture = Future.value(syncInfo);
        _isCheckingSchedule = false;
      });

      final message = syncInfo.status == 'already_running'
          ? 'Синхронизация уже выполняется'
          : syncInfo.changedGroupsCount > 0
          ? 'Расписание обновлено'
          : 'Новых изменений не найдено';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (_) {
      if (!mounted) return;

      setState(() => _isCheckingSchedule = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось проверить расписание')),
      );
    }
  }

  void _reloadScheduleStatus() {
    setState(() {
      _syncInfoFuture = ApiService.getScheduleSyncInfo();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Расписание',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Выберите раздел',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Расписание занятий, преподавателей и графики',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          FutureBuilder<ScheduleSyncInfo>(
            future: _syncInfoFuture,
            builder: (context, snapshot) {
              final subtitle = _scheduleStatusSubtitle(snapshot);

              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.65),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.update_rounded,
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Актуальность расписания',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: _isCheckingSchedule
                          ? 'Проверяем расписание'
                          : 'Проверить сейчас',
                      onPressed: _isCheckingSchedule ? null : _checkScheduleNow,
                      icon: _isCheckingSchedule
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.sync_rounded),
                    ),
                    IconButton(
                      tooltip: 'Обновить статус',
                      onPressed: _reloadScheduleStatus,
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          const _SectionTitle('Расписание'),
          _MenuCard(
            title: 'Поиск по группам и преподавателям',
            subtitle: 'Быстрый поиск нужного расписания',
            icon: Icons.search_rounded,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const GroupsScreen()),
              );
            },
          ),
          _MenuCard(
            title: 'Студенты очной и очно-заочной форм',
            subtitle: 'Расписание для основных учебных групп',
            icon: Icons.school_rounded,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const InstitutesScheduleScreen(
                    form: 'full-time',
                    title: 'Очная и очно-заочная форма',
                  ),
                ),
              );
            },
          ),
          _MenuCard(
            title: 'Студенты заочной формы',
            subtitle: 'Расписание сессий и занятий',
            icon: Icons.menu_book_rounded,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const InstitutesScheduleScreen(
                    form: 'part-time',
                    title: 'Заочная форма обучения',
                  ),
                ),
              );
            },
          ),
          _MenuCard(
            title: 'Военный учебный центр',
            subtitle: 'Отдельное расписание занятий',
            icon: Icons.military_tech_rounded,
            onTap: () {},
          ),
          _MenuCard(
            title: 'ГИА',
            subtitle: 'Государственная итоговая аттестация',
            icon: Icons.assignment_rounded,
            onTap: () {},
          ),
          const SizedBox(height: 20),
          const _SectionTitle('Графики'),
          _MenuCard(
            title: 'Ликвидация академической задолженности',
            subtitle: 'Графики пересдач и консультаций',
            icon: Icons.event_available_rounded,
            onTap: () {},
          ),
        ],
      ),
    );
  }

  String _scheduleStatusSubtitle(AsyncSnapshot<ScheduleSyncInfo> snapshot) {
    if (_isCheckingSchedule) {
      return 'Проверяем сайт расписания. Это может занять несколько минут.';
    }

    if (snapshot.connectionState == ConnectionState.waiting) {
      return 'Проверяем последнее изменение расписания...';
    }

    if (snapshot.hasError) {
      return 'Не удалось получить дату последнего обновления';
    }

    final syncInfo = snapshot.data;
    if (syncInfo == null) {
      return 'Изменения расписания пока не зафиксированы';
    }

    final lines = <String>[];
    final lastContentUpdateAt = syncInfo.lastContentUpdateAt;
    if (lastContentUpdateAt == null) {
      lines.add('Изменения расписания пока не зафиксированы');
    } else {
      lines.add(
        'Последнее изменение расписания: '
        '${DateFormat('dd.MM.yyyy HH:mm').format(lastContentUpdateAt)}',
      );
    }

    final finishedAt = syncInfo.finishedAt;
    if (finishedAt != null) {
      lines.add(
        'Последняя проверка сайта: '
        '${DateFormat('dd.MM.yyyy HH:mm').format(finishedAt)}',
      );
    }

    if (syncInfo.failedGroupsCount > 0) {
      lines.add('Групп с ошибкой проверки: ${syncInfo.failedGroupsCount}');
    }

    return lines.join('\n');
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: colorScheme.primary,
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _MenuCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.65),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: colorScheme.primary, size: 27),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
