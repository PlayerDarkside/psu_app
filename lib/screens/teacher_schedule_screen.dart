import 'package:flutter/material.dart';
import '../models/lesson.dart';
import '../services/schedule_service.dart';

class TeacherScheduleScreen extends StatefulWidget {
  final String teacher;

  const TeacherScheduleScreen({super.key, required this.teacher});

  @override
  State<TeacherScheduleScreen> createState() => _TeacherScheduleScreenState();
}

class _TeacherScheduleScreenState extends State<TeacherScheduleScreen> {
  late Future<List<Lesson>> future;

  @override
  void initState() {
    super.initState();
    future = ApiService.getTeacherSchedule(widget.teacher);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.teacher)),
      body: FutureBuilder<List<Lesson>>(
        future: future,
        builder: (_, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final lessons = snap.data ?? [];

          if (lessons.isEmpty) {
            return const Center(child: Text('Расписание не найдено'));
          }

          return ListView.builder(
            itemCount: lessons.length,
            itemBuilder: (_, i) {
              final l = lessons[i];
              return Card(
                margin: const EdgeInsets.all(8),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${l.day} • ${l.time}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(l.subject),
                      Text('Группа: ${l.groupName ?? ''}'),
                      Text('Аудитория: ${l.room}, ${l.building}'),
                      Text('Неделя: ${l.week}'),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
