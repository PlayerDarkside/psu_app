import 'package:flutter/material.dart';
import 'package:psu_app/screens/schedule_screens/teacher_schedule_screen.dart';
import '../services/api_service.dart';

class TeachersScreen extends StatefulWidget {
  const TeachersScreen({super.key});

  @override
  State<TeachersScreen> createState() => _TeachersScreenState();
}

class _TeachersScreenState extends State<TeachersScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<String> teachers = [];
  bool loading = false;

  void searchTeachers(String query) async {
    setState(() => loading = true);
    teachers = await ApiService.searchTeachers(query);
    setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Преподаватели')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                  labelText: 'Поиск преподавателя',
                  border: OutlineInputBorder()),
              onChanged: searchTeachers,
            ),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: teachers.length,
                    itemBuilder: (_, i) => ListTile(
                      title: Text(teachers[i]),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                TeacherScheduleScreen(teacher: teachers[i]),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
