import 'package:flutter/material.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../../models/lesson.dart';
import '../../services/api_service.dart';
import '../../services/notification_service.dart';

class ScheduleScreen extends StatefulWidget {
  final String title;
  final String? groupName;
  final String? teacherName;
  final String? form;

  const ScheduleScreen({
    super.key,
    required this.title,
    this.groupName,
    this.teacherName,
    this.form,
  });

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  late Future<List<Lesson>> future;

  final ItemScrollController _itemScrollController = ItemScrollController();

  bool _didScrollToActualDate = false;
  DateTime? _startDate;
  DateTime? _endDate;
  String? _selectedTeacher;

  @override
  void initState() {
    super.initState();

    if (widget.teacherName != null) {
      future = ApiService.getTeacherSchedule(widget.teacherName!);
    } else if (widget.groupName != null) {
      future = ApiService.getGroupSchedule(widget.groupName!);
    } else {
      future = Future.value([]);
    }
  }

  Map<String, List<Lesson>> _groupByDay(List<Lesson> lessons) {
    final grouped = <String, List<Lesson>>{};

    for (final lesson in lessons) {
      if (lesson.subject.trim().isEmpty) continue;

      final day = lesson.day.trim().isEmpty ? 'Без даты' : lesson.day.trim();
      grouped.putIfAbsent(day, () => []);
      grouped[day]!.add(lesson);
    }

    return grouped;
  }

  List<MapEntry<String, List<Lesson>>> _prepareEntries(List<Lesson> lessons) {
    final grouped = _groupByDay(lessons);
    final entries = grouped.entries.where((e) => e.value.isNotEmpty).toList();

    return entries;
  }

  String _formatDayTitle(String rawDay) {
    final parts = rawDay.split(',');
    if (parts.length < 2) return rawDay;

    final day = parts[0].trim();
    final date = parts[1].trim();

    final map = {
      'ПНД': 'Понедельник',
      'ВТР': 'Вторник',
      'СРД': 'Среда',
      'ЧТВ': 'Четверг',
      'ПТН': 'Пятница',
      'СБТ': 'Суббота',
      'ВСК': 'Воскресенье',
    };

    return '${map[day] ?? day}, $date';
  }

  DateTime? _extractDate(String rawDay) {
    final regex = RegExp(r'(\d{2})\.(\d{2})\.(\d{2,4})');
    final match = regex.firstMatch(rawDay);

    if (match == null) return null;

    final day = int.tryParse(match.group(1)!);
    final month = int.tryParse(match.group(2)!);
    var year = int.tryParse(match.group(3)!);

    if (day == null || month == null || year == null) return null;

    if (year < 100) year += 2000;

    return DateTime(year, month, day);
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day.$month.${date.year}';
  }

  List<String> _extractTeachers(List<Lesson> lessons) {
    final teachers = lessons
        .map((lesson) => lesson.teacher.trim())
        .where((teacher) => teacher.isNotEmpty)
        .toSet()
        .toList();

    teachers.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return teachers;
  }

  List<Lesson> _filterLessons(List<Lesson> lessons) {
    final startDate = _startDate == null ? null : _dateOnly(_startDate!);
    final endDate = _endDate == null ? null : _dateOnly(_endDate!);
    final selectedTeacher = _selectedTeacher?.toLowerCase();

    return lessons.where((lesson) {
      if (selectedTeacher != null &&
          !lesson.teacher.toLowerCase().contains(selectedTeacher)) {
        return false;
      }

      if (startDate == null && endDate == null) {
        return true;
      }

      final lessonDate = _extractDate(lesson.day);
      if (lessonDate == null) {
        return false;
      }

      final cleanLessonDate = _dateOnly(lessonDate);

      if (startDate != null && cleanLessonDate.isBefore(startDate)) {
        return false;
      }

      if (endDate != null && cleanLessonDate.isAfter(endDate)) {
        return false;
      }

      return true;
    }).toList();
  }

  void _setSingleDate(DateTime date) {
    setState(() {
      _startDate = _dateOnly(date);
      _endDate = _dateOnly(date);
      _didScrollToActualDate = false;
    });
  }

  void _setDateRange(DateTimeRange range) {
    setState(() {
      _startDate = _dateOnly(range.start);
      _endDate = _dateOnly(range.end);
      _didScrollToActualDate = false;
    });
  }

  void _clearDateFilter() {
    setState(() {
      _startDate = null;
      _endDate = null;
      _didScrollToActualDate = false;
    });
  }

  void _setTeacherFilter(String? teacher) {
    setState(() {
      _selectedTeacher = teacher;
      _didScrollToActualDate = false;
    });
  }

  void _clearFilters() {
    setState(() {
      _startDate = null;
      _endDate = null;
      _selectedTeacher = null;
      _didScrollToActualDate = false;
    });
  }

  Future<void> _pickSingleDate() async {
    final now = DateTime.now();
    final initialDate = _startDate ?? now;
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year + 3),
    );

    if (pickedDate != null) {
      _setSingleDate(pickedDate);
    }
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final pickedRange = await showDateRangePicker(
      context: context,
      initialDateRange: _startDate != null && _endDate != null
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : null,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year + 3),
    );

    if (pickedRange != null) {
      _setDateRange(pickedRange);
    }
  }

  bool get _hasFilters =>
      _startDate != null || _endDate != null || _selectedTeacher != null;

  String get _dateFilterLabel {
    if (_startDate == null || _endDate == null) {
      return 'Дата';
    }

    if (_startDate == _endDate) {
      return _formatDate(_startDate!);
    }

    return '${_formatDate(_startDate!)} - ${_formatDate(_endDate!)}';
  }

  int? _findActualIndex(List<MapEntry<String, List<Lesson>>> entries) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    int? nearestFutureIndex;
    DateTime? nearestFutureDate;

    for (int i = 0; i < entries.length; i++) {
      final date = _extractDate(entries[i].key);
      if (date == null) continue;

      final cleanDate = DateTime(date.year, date.month, date.day);

      if (cleanDate == today) return i;

      if (cleanDate.isAfter(today)) {
        if (nearestFutureDate == null ||
            cleanDate.isBefore(nearestFutureDate)) {
          nearestFutureDate = cleanDate;
          nearestFutureIndex = i;
        }
      }
    }

    return nearestFutureIndex;
  }

  void _scrollToActualDate(List<MapEntry<String, List<Lesson>>> entries) {
    if (_didScrollToActualDate) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_didScrollToActualDate || !mounted) return;
      if (!_itemScrollController.isAttached) return;

      final index = _findActualIndex(entries);

      if (index == null) {
        _didScrollToActualDate = true;
        return;
      }

      _itemScrollController.scrollTo(
        index: index + 1,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOut,
        alignment: 0.08,
      );

      _didScrollToActualDate = true;
    });
  }

  void _scrollToFilters() {
    if (!_itemScrollController.isAttached) return;

    _itemScrollController.scrollTo(
      index: 0,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      alignment: 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: 'Фильтры',
            icon: Icon(_hasFilters ? Icons.filter_alt : Icons.tune_rounded),
            onPressed: _scrollToFilters,
          ),
        ],
      ),
      body: FutureBuilder<List<Lesson>>(
        future: future,
        builder: (_, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Ошибка загрузки расписания:\n${snap.error}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colorScheme.error),
                ),
              ),
            );
          }

          final lessons = snap.data ?? [];

          final filteredLessons = _filterLessons(lessons);
          final entries = _prepareEntries(filteredLessons);
          _scrollToActualDate(entries);
          final teachers = _extractTeachers(lessons);

          return ScrollablePositionedList.builder(
            itemScrollController: _itemScrollController,
            padding: const EdgeInsets.all(16),
            itemCount: entries.length + (entries.isEmpty ? 2 : 1),
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _ScheduleHeader(
                        groupName:
                            widget.groupName ??
                            widget.teacherName ??
                            widget.title,
                      ),
                      const SizedBox(height: 12),
                      _ScheduleFilters(
                        teachers: teachers,
                        selectedTeacher: _selectedTeacher,
                        dateFilterLabel: _dateFilterLabel,
                        hasFilters: _hasFilters,
                        onSingleDateTap: _pickSingleDate,
                        onDateRangeTap: _pickDateRange,
                        onClearDateTap: _clearDateFilter,
                        onTeacherChanged: _setTeacherFilter,
                        onClearFilters: _clearFilters,
                      ),
                    ],
                  ),
                );
              }

              if (entries.isEmpty) {
                return _EmptyFilteredSchedule(
                  hasFilters: _hasFilters,
                  onClearFilters: _clearFilters,
                );
              }

              final entry = entries[index - 1];

              return _DaySection(
                title: _formatDayTitle(entry.key),
                lessons: entry.value,
                isTeacherSchedule: widget.teacherName != null,
              );
            },
          );
        },
      ),
    );
  }
}

class _ScheduleHeader extends StatelessWidget {
  final String groupName;

  const _ScheduleHeader({required this.groupName});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colorScheme.primary,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: colorScheme.onPrimary.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              Icons.calendar_month_outlined,
              color: colorScheme.onPrimary,
              size: 30,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Расписание занятий',
                  style: TextStyle(
                    color: colorScheme.onPrimary.withValues(alpha: 0.78),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  groupName,
                  style: TextStyle(
                    color: colorScheme.onPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleFilters extends StatelessWidget {
  final List<String> teachers;
  final String? selectedTeacher;
  final String dateFilterLabel;
  final bool hasFilters;
  final VoidCallback onSingleDateTap;
  final VoidCallback onDateRangeTap;
  final VoidCallback onClearDateTap;
  final ValueChanged<String?> onTeacherChanged;
  final VoidCallback onClearFilters;

  const _ScheduleFilters({
    required this.teachers,
    required this.selectedTeacher,
    required this.dateFilterLabel,
    required this.hasFilters,
    required this.onSingleDateTap,
    required this.onDateRangeTap,
    required this.onClearDateTap,
    required this.onTeacherChanged,
    required this.onClearFilters,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: PopupMenuButton<_DateFilterAction>(
                  tooltip: 'Дата',
                  onSelected: (action) {
                    switch (action) {
                      case _DateFilterAction.singleDate:
                        onSingleDateTap();
                      case _DateFilterAction.dateRange:
                        onDateRangeTap();
                      case _DateFilterAction.clear:
                        onClearDateTap();
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: _DateFilterAction.singleDate,
                      child: ListTile(
                        leading: Icon(Icons.today_outlined),
                        title: Text('Конкретная дата'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    PopupMenuItem(
                      value: _DateFilterAction.dateRange,
                      child: ListTile(
                        leading: Icon(Icons.date_range_outlined),
                        title: Text('Промежуток дат'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    PopupMenuItem(
                      value: _DateFilterAction.clear,
                      child: ListTile(
                        leading: Icon(Icons.close_rounded),
                        title: Text('Сбросить дату'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                  child: _FilterButtonContent(
                    icon: Icons.event_outlined,
                    label: dateFilterLabel,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.filledTonal(
                tooltip: 'Сбросить фильтры',
                onPressed: hasFilters ? onClearFilters : null,
                icon: const Icon(Icons.filter_alt_off_outlined),
              ),
            ],
          ),
          if (teachers.isNotEmpty) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey(selectedTeacher ?? 'all_teachers'),
              initialValue: selectedTeacher,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Преподаватель',
                prefixIcon: Icon(Icons.person_search_outlined),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
              ),
              items: [
                const DropdownMenuItem<String>(
                  value: null,
                  child: Text('Все преподаватели'),
                ),
                ...teachers.map(
                  (teacher) => DropdownMenuItem<String>(
                    value: teacher,
                    child: Text(teacher, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
              onChanged: onTeacherChanged,
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterButtonContent extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FilterButtonContent({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: colorScheme.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Icon(Icons.arrow_drop_down_rounded, color: colorScheme.primary),
        ],
      ),
    );
  }
}

class _EmptyFilteredSchedule extends StatelessWidget {
  final bool hasFilters;
  final VoidCallback onClearFilters;

  const _EmptyFilteredSchedule({
    required this.hasFilters,
    required this.onClearFilters,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 12),
      child: Column(
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 44,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            'Занятия не найдены',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasFilters
                ? 'Попробуйте изменить дату или преподавателя'
                : 'Расписание не найдено',
            textAlign: TextAlign.center,
            style: TextStyle(color: colorScheme.onSurfaceVariant),
          ),
          if (hasFilters) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onClearFilters,
              icon: const Icon(Icons.filter_alt_off_outlined),
              label: const Text('Сбросить фильтры'),
            ),
          ],
        ],
      ),
    );
  }
}

enum _DateFilterAction { singleDate, dateRange, clear }

class _DaySection extends StatelessWidget {
  final String title;
  final List<Lesson> lessons;
  final bool isTeacherSchedule;

  const _DaySection({
    required this.title,
    required this.lessons,
    required this.isTeacherSchedule,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DayHeader(title: title),
          const SizedBox(height: 10),
          ...lessons.map(
            (lesson) => _LessonCard(
              lesson: lesson,
              isTeacherSchedule: isTeacherSchedule,
            ),
          ),
        ],
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  final String title;

  const _DayHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Container(
          width: 5,
          height: 24,
          decoration: BoxDecoration(
            color: colorScheme.primary,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

class _LessonCard extends StatelessWidget {
  final Lesson lesson;
  final bool isTeacherSchedule;

  const _LessonCard({required this.lesson, required this.isTeacherSchedule});

  DateTime? _parseLessonDateTime(Lesson lesson) {
    try {
      final dateRegex = RegExp(r'(\d{2})\.(\d{2})\.(\d{2,4})');
      final dateMatch = dateRegex.firstMatch(lesson.day);

      if (dateMatch == null) return null;

      final day = int.parse(dateMatch.group(1)!);
      final month = int.parse(dateMatch.group(2)!);
      var year = int.parse(dateMatch.group(3)!);

      if (year < 100) year += 2000;

      final startTime = lesson.time.split('-').first.trim();
      final timeParts = startTime.split(':');

      return DateTime(
        year,
        month,
        day,
        int.parse(timeParts[0]),
        int.parse(timeParts[1]),
      );
    } catch (_) {
      return null;
    }
  }

  Future<int?> _selectReminderMinutes(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return showModalBottomSheet<int>(
      context: context,
      backgroundColor: colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Когда напомнить?',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                _reminderOption(context, 5),
                _reminderOption(context, 10),
                _reminderOption(context, 15),
                _reminderOption(context, 30),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _reminderOption(BuildContext context, int minutes) {
    return ListTile(
      leading: const Icon(Icons.notifications_active_outlined),
      title: Text('За $minutes минут до пары'),
      onTap: () => Navigator.pop(context, minutes),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final subject = lesson.subject.trim();
    final teacher = lesson.teacher.trim();
    final room = lesson.room.trim();
    final building = lesson.building?.trim() ?? '';
    final groups = lesson.groupName.trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.65),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: theme.brightness == Brightness.dark ? 0.18 : 0.045,
            ),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _TimeBadge(time: lesson.time),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subject,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurface,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 12),
                if (isTeacherSchedule && groups.isNotEmpty)
                  _GroupChips(groupsText: groups)
                else if (teacher.isNotEmpty)
                  _InfoRow(icon: Icons.person_outline, text: teacher),
                if (room.isNotEmpty)
                  _InfoRow(
                    icon: Icons.meeting_room_outlined,
                    text: building.isNotEmpty ? '$room, $building' : room,
                  ),
                if (lesson.week != 0) ...[
                  const SizedBox(height: 8),
                  _SmallChip(text: 'Неделя ${lesson.week}'),
                ],
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.notifications_none_rounded),
            color: colorScheme.primary,
            onPressed: () async {
              final lessonDateTime = _parseLessonDateTime(lesson);

              if (lessonDateTime == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Не удалось определить время пары'),
                  ),
                );
                return;
              }

              final minutesBefore = await _selectReminderMinutes(context);

              if (!context.mounted || minutesBefore == null) return;

              await NotificationService.scheduleLessonReminder(
                id: lesson.id,
                subject: lesson.subject,
                time: lesson.time,
                room: lesson.room,
                lessonDateTime: lessonDateTime,
                minutesBefore: minutesBefore,
              );

              if (!context.mounted) return;

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Напоминание включено за $minutesBefore минут'),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TimeBadge extends StatelessWidget {
  final String time;

  const _TimeBadge({required this.time});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final cleanTime = time.trim();
    final parts = cleanTime.split('-');
    final start = parts.isNotEmpty ? parts[0].trim() : cleanTime;
    final end = parts.length > 1 ? parts[1].trim() : '';

    return Container(
      width: 76,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(Icons.schedule_outlined, size: 18, color: colorScheme.primary),
          const SizedBox(height: 6),
          Text(
            start,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: colorScheme.primary,
            ),
          ),
          if (end.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              end,
              style: TextStyle(
                fontSize: 11,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: colorScheme.primary),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                color: colorScheme.onSurfaceVariant,
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupChips extends StatelessWidget {
  final String groupsText;

  const _GroupChips({required this.groupsText});

  @override
  Widget build(BuildContext context) {
    final groups = groupsText
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: groups.map((group) {
          return ActionChip(
            avatar: const Icon(Icons.groups_outlined, size: 18),
            label: Text(group),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      ScheduleScreen(title: group, groupName: group),
                ),
              );
            },
          );
        }).toList(),
      ),
    );
  }
}

class _SmallChip extends StatelessWidget {
  final String text;

  const _SmallChip({required this.text});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colorScheme.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: colorScheme.primary,
        ),
      ),
    );
  }
}
