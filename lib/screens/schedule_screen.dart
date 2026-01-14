import 'package:flutter/material.dart';
import '../models/lesson.dart';
import '../services/api_service.dart';

class ScheduleScreen extends StatefulWidget {
  final String groupName;

  const ScheduleScreen({super.key, required this.groupName});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  // Инициализируем пустым Future, чтобы избежать LateInitializationError
  late Future<List<Lesson>> future = Future.value([]);

  @override
  void initState() {
    super.initState();
    _loadSchedule();
  }

  // Асинхронная загрузка расписания
  void _loadSchedule() async {
    print("Выбрана группа: ${widget.groupName}");
    try {
      final lessons = await ApiService.getGroupSchedule(widget.groupName);
      print("Получено занятий: ${lessons.length}");
      // Обновляем Future для FutureBuilder
      setState(() {
        future = Future.value(lessons);
      });
    } catch (e) {
      print("Ошибка при загрузке расписания: $e");
      setState(() {
        future = Future.value([]);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Расписание ${widget.groupName}')),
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
                      Text('Преподаватель: ${l.teacher}'),
                      Text('Аудитория: ${l.room}${l.building != null ? ', ${l.building}' : ''}'),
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
