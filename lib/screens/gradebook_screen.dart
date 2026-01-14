import 'package:flutter/material.dart';
import '../models/grade.dart';
import '../services/api_service.dart';

class GradebookScreen extends StatefulWidget {
  final int studentId;
  final String studentName;

  const GradebookScreen({super.key, required this.studentId, required this.studentName});

  @override
  State<GradebookScreen> createState() => _GradebookScreenState();
}

class _GradebookScreenState extends State<GradebookScreen> {
  List<Grade> grades = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _fetchGrades();
  }

  Future<void> _fetchGrades() async {
    final fetched = await ApiService.getGrades(widget.studentId);
    if (!mounted) return;
    setState(() {
      grades = fetched;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Зачётная книжка — ${widget.studentName}')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : grades.isEmpty
              ? const Center(child: Text('Оценок нет'))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: grades.length,
                  separatorBuilder: (_, __) => const Divider(),
                  itemBuilder: (context, index) {
                    final grade = grades[index];
                    return ListTile(
                      title: Text(grade.subject),
                      subtitle: Text('Семестр ${grade.semester} — ${grade.examType}'),
                      trailing: Text(
                        grade.grade,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: (grade.grade == '2' || grade.grade == 'Незачёт') ? Colors.red : Colors.green,
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
