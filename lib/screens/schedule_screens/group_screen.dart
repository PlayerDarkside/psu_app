import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import 'schedule_screen.dart';

class GroupsScreen extends StatefulWidget {
  final String form;
  final String title;

  const GroupsScreen({
    super.key,
    this.form = 'all',
    this.title = 'Поиск расписания',
  });

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  bool isGroupsMode = true;
  bool isLoading = false;

  List<String> groups = [];
  List<String> teachers = [];

  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    searchController.addListener(_onSearchChanged);
  }

  Future<void> _onSearchChanged() async {
    final query = searchController.text.trim();

    if (query.isEmpty) {
      setState(() {
        groups = [];
        teachers = [];
        isLoading = false;
      });
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      if (isGroupsMode) {
        final result = await ApiService.searchGroups(query);

        if (!mounted) return;

        setState(() {
          groups = result;
          isLoading = false;
        });
      } else {
        final result = await ApiService.searchTeachers(query);

        if (!mounted) return;

        setState(() {
          teachers = result;
          isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      debugPrint('Ошибка поиска: $e');
    }
  }

  void _switchMode(bool groupsMode) {
    setState(() {
      isGroupsMode = groupsMode;
      searchController.clear();
      groups = [];
      teachers = [];
      isLoading = false;
    });
  }

  void _openGroupSchedule(String group) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ScheduleScreen(title: group, groupName: group, form: widget.form),
      ),
    );
  }

  void _openTeacherSchedule(String teacher) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ScheduleScreen(title: teacher, teacherName: teacher),
      ),
    );
  }

  @override
  void dispose() {
    searchController.removeListener(_onSearchChanged);
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: Text(widget.title)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _ModeSwitcher(isGroupsMode: isGroupsMode, onChanged: _switchMode),
            const SizedBox(height: 16),
            TextField(
              controller: searchController,
              decoration: InputDecoration(
                labelText: isGroupsMode
                    ? 'Поиск группы'
                    : 'Поиск преподавателя',
                prefixIcon: const Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: isGroupsMode ? _buildGroupsList() : _buildTeachersList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupsList() {
    if (searchController.text.trim().isEmpty) {
      return const Center(child: Text('Введите номер группы'));
    }

    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (groups.isEmpty) {
      return const Center(child: Text('Группы не найдены'));
    }

    return ListView.separated(
      itemCount: groups.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final group = groups[i];

        return _SearchCard(
          title: group,
          subtitle: 'Студенческая группа',
          icon: Icons.groups,
          onTap: () => _openGroupSchedule(group),
        );
      },
    );
  }

  Widget _buildTeachersList() {
    if (searchController.text.trim().isEmpty) {
      return const Center(child: Text('Введите ФИО преподавателя'));
    }

    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (teachers.isEmpty) {
      return const Center(child: Text('Преподаватели не найдены'));
    }

    return ListView.separated(
      itemCount: teachers.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final teacher = teachers[i];

        return _SearchCard(
          title: teacher,
          subtitle: 'Преподаватель',
          icon: Icons.person,
          onTap: () => _openTeacherSchedule(teacher),
        );
      },
    );
  }
}

class _ModeSwitcher extends StatelessWidget {
  final bool isGroupsMode;
  final ValueChanged<bool> onChanged;

  const _ModeSwitcher({required this.isGroupsMode, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _ModeButton(
            title: 'Группы',
            selected: isGroupsMode,
            onTap: () => onChanged(true),
          ),
          _ModeButton(
            title: 'Преподаватели',
            selected: !isGroupsMode,
            onTap: () => onChanged(false),
          ),
        ],
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final String title;
  final bool selected;
  final VoidCallback onTap;

  const _ModeButton({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? colorScheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? colorScheme.onPrimary : colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _SearchCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: theme.cardColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.65),
            ),
          ),
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: colorScheme.primary.withValues(alpha: 0.12),
              child: Icon(icon, color: colorScheme.primary),
            ),
            title: Text(
              title,
              style: TextStyle(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              subtitle,
              style: TextStyle(color: colorScheme.onSurfaceVariant),
            ),
            trailing: Icon(
              Icons.arrow_forward_ios,
              size: 18,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
