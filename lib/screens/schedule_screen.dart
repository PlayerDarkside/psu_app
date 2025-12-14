import 'package:flutter/material.dart';
import '../models/lesson.dart';
import '../services/schedule_parser.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Lesson> lessons = [];
  List<Lesson> filteredLessons = [];

  final List<String> groups = ['Все', '0423-01', '0423-02', '0423-03'];
  String selectedGroup = 'Все';

  final List<String> weekdays = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб'];
  String selectedDay = 'Пн';

  int selectedWeek = 1; 

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSchedule();
    _searchController.addListener(_filterLessons);
  }

  Future<void> _loadSchedule() async {
    setState(() => isLoading = true);
    lessons = await ScheduleService.fetchSchedule();
    filteredLessons = List.from(lessons);
    setState(() => isLoading = false);
  }

  void _filterLessons() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      filteredLessons = lessons.where((lesson) {
        final matchesTeacher = lesson.teacher.toLowerCase().contains(query);
        final matchesGroup = selectedGroup == 'Все' || lesson.group == selectedGroup;
        final matchesDay = lesson.day == selectedDay; 
        final matchesWeek = lesson.week == selectedWeek;
        return matchesTeacher && matchesGroup && matchesDay && matchesWeek;
      }).toList();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Расписание')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              children: [
                const Text('Неделя: '),
                DropdownButton<int>(
                  value: selectedWeek,
                  items: [1, 2]
                      .map((w) => DropdownMenuItem(value: w, child: Text('Неделя $w')))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      selectedWeek = value;
                      _filterLessons();
                    }
                  },
                ),
                const SizedBox(width: 24),
                const Text('День: '),
                DropdownButton<String>(
                  value: selectedDay,
                  items: weekdays
                      .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      selectedDay = value;
                      _filterLessons();
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Поиск по преподавателю
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                labelText: 'Поиск по преподавателю',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Выбор группы
            DropdownButtonFormField<String>(
              value: selectedGroup,
              items: groups.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
              onChanged: (value) {
                if (value != null) {
                  selectedGroup = value;
                  _filterLessons();
                }
              },
              decoration: InputDecoration(
                labelText: 'Выберите группу',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),

            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : filteredLessons.isEmpty
                      ? const Center(child: Text('Пар не найдено'))
                      : ListView.builder(
                          itemCount: filteredLessons.length,
                          itemBuilder: (context, index) {
                            final lesson = filteredLessons[index];
                            return Card(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 2,
                              margin: const EdgeInsets.symmetric(vertical: 6),
                              child: ListTile(
                                title: Text('${lesson.subject}'),
                                subtitle: Text(
                                  '${lesson.teacher}\n${lesson.time}\n'
                                  'Группа: ${lesson.group}\n'
                                  'Аудитория: ${lesson.room}\n'
                                  'Корпус: ${lesson.building}',
                                ),
                                isThreeLine: false,
                                contentPadding: const EdgeInsets.all(12),
                                onTap: () {
                                  showDialog(
                                    context: context,
                                    builder: (_) => AlertDialog(
                                      title: Text(lesson.subject),
                                      content: Text(
                                        'Преподаватель: ${lesson.teacher}\n'
                                        'Время: ${lesson.time}\n'
                                        'Группа: ${lesson.group}\n'
                                        'Аудитория: ${lesson.room}\n'
                                        'Корпус: ${lesson.building}\n'
                                        'Дата: ${lesson.date ?? "не указано"}',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(context),
                                          child: const Text('Закрыть'),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
