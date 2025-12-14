import 'package:flutter/material.dart';
import '../models/grade.dart';
import '../services/grade_service.dart';

class GradebookScreen extends StatefulWidget {
  final String studentName;

  const GradebookScreen({super.key, required this.studentName});

  @override
  State<GradebookScreen> createState() => _GradebookScreenState();
}

class _GradebookScreenState extends State<GradebookScreen> {
  late Future<List<Grade>> gradesFuture;
  int currentSemesterIndex = 0;
  List<String> semesters = [];

  @override
  void initState() {
    super.initState();
    gradesFuture = GradeService.fetchGrades();
  }

  Color _gradeColor(Grade grade) {
    switch (grade.type) {
      case GradeType.passFail:
        return grade.grade == 'З' ? Colors.green : Colors.red;
      case GradeType.gradedPass:
      case GradeType.exam:
        switch (grade.grade) {
          case '5':
            return Colors.green;
          case '4':
            return Colors.blue;
          case '3':
            return Colors.orange;
          case '2':
            return Colors.red;
          default:
            return Colors.grey;
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Зачётка')),
      body: FutureBuilder<List<Grade>>(
        future: gradesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(child: Text('Ошибка загрузки данных'));
          }

          final grades = snapshot.data!;
          semesters = grades.map((g) => g.semester).toSet().toList();

          final currentSemester = semesters[currentSemesterIndex];
          final semesterGrades =
              grades.where((g) => g.semester == currentSemester).toList();

          return Column(
            children: [
              Container(
                width: double.infinity,
                color: Colors.blue.shade50,
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  widget.studentName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

              // Горизонтальный скролл семестров
              SizedBox(
                height: 50,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  itemCount: semesters.length,
                  itemBuilder: (context, index) {
                    final sem = semesters[index];
                    final isSelected = index == currentSemesterIndex;
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          currentSemesterIndex = index;
                        });
                      },
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected ? Colors.blue : Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          sem,
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.black87,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Список оценок
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: semesterGrades.length,
                  itemBuilder: (context, index) {
                    final grade = semesterGrades[index];
                    return Card(
                      elevation: 3,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        title: Text(
                          grade.subject,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        subtitle: Text(grade.teacher),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: _gradeColor(grade).withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            grade.grade,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: _gradeColor(grade),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
