import 'package:flutter/material.dart';
import 'schedule_screen.dart';
import '../../services/api_service.dart';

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

  late Future<List<String>> groupsFuture;
  List<String> allGroups = [];
  List<String> filteredGroups = [];
  List<String> teachers = [];

  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();

    groupsFuture = ApiService.getGroups(form: widget.form);

    groupsFuture.then((value) {
      if (!mounted) return;
      setState(() {
        allGroups = value;
        filteredGroups = value;
      });
    });

    searchController.addListener(_onSearchChanged);
  }

  Future<void> _onSearchChanged() async {
    final query = searchController.text.trim().toLowerCase();

    if (isGroupsMode) {
      setState(() {
        filteredGroups = allGroups
            .where((g) => g.toLowerCase().contains(query))
            .toList();
      });
    } else {
      if (query.isEmpty) {
        setState(() {
          teachers = [];
        });
        return;
      }

      final result = await ApiService.searchTeachers(query);

      if (!mounted) return;

      setState(() {
        teachers = result;
      });
    }
  }

  void _switchMode(bool groupsMode) {
    setState(() {
      isGroupsMode = groupsMode;
      searchController.clear();
      teachers = [];
      filteredGroups = allGroups;
    });
  }

  void _openGroupSchedule(String group) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ScheduleScreen(
          title: group,
          groupName: group,
          form: widget.form,
        ),
      ),
    );
  }

  void _openTeacherSchedule(String teacher) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ScheduleScreen(
          title: teacher,
          teacherName: teacher,
        ),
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
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: const Color(0xFF7B91EA),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFE9ECFF),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  _ModeButton(
                    title: 'Группы',
                    selected: isGroupsMode,
                    onTap: () => _switchMode(true),
                  ),
                  _ModeButton(
                    title: 'Преподаватели',
                    selected: !isGroupsMode,
                    onTap: () => _switchMode(false),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            TextField(
              controller: searchController,
              decoration: InputDecoration(
                labelText: isGroupsMode
                    ? 'Поиск группы'
                    : 'Поиск преподавателя',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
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
    return FutureBuilder<List<String>>(
      future: groupsFuture,
      builder: (_, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snap.hasError) {
          return const Center(child: Text('Ошибка загрузки групп'));
        }

        if (filteredGroups.isEmpty) {
          return const Center(child: Text('Группы не найдены'));
        }

        return ListView.separated(
          itemCount: filteredGroups.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final group = filteredGroups[i];

            return _SearchCard(
              title: group,
              subtitle: 'Студенческая группа',
              icon: Icons.groups,
              onTap: () => _openGroupSchedule(group),
            );
          },
        );
      },
    );
  }

  Widget _buildTeachersList() {
    if (searchController.text.trim().isEmpty) {
      return const Center(
        child: Text('Введите ФИО преподавателя'),
      );
    }

    if (teachers.isEmpty) {
      return const Center(
        child: Text('Преподаватели не найдены'),
      );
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
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF7B91EA) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? Colors.white : const Color(0xFF4D5B9A),
              fontWeight: FontWeight.w600,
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
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFE9ECFF),
          child: Icon(
            icon,
            color: const Color(0xFF7B91EA),
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 18,
        ),
      ),
    );
  }
}