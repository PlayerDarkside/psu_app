import '../models/grade.dart';

class GradeService {
  static Future<List<Grade>> fetchGrades() async {
    await Future.delayed(const Duration(seconds: 1));

    return [
      // Семестр 1
      Grade(subject: 'Математика', grade: '5', teacher: 'Иванов И.И.', semester: '1 семестр', type: GradeType.gradedPass),
      Grade(subject: 'Физика', grade: '4', teacher: 'Петров П.П.', semester: '1 семестр', type: GradeType.exam),
      Grade(subject: 'История', grade: 'З', teacher: 'Смирнова М.М.', semester: '1 семестр', type: GradeType.passFail),

      // Семестр 2
      Grade(subject: 'Программирование', grade: '5', teacher: 'Сидоров С.С.', semester: '2 семестр', type: GradeType.exam),
      Grade(subject: 'Базы данных', grade: '4', teacher: 'Кузнецов К.К.', semester: '2 семестр', type: GradeType.gradedPass),
      Grade(subject: 'Физкультура', grade: 'З', teacher: 'Орлов А.А.', semester: '2 семестр', type: GradeType.passFail),

      // Семестр 5 (начало 3 курса)
      Grade(subject: 'Алгоритмы', grade: '5', teacher: 'Иванов И.И.', semester: '5 семестр', type: GradeType.exam),
      Grade(subject: 'Сети', grade: '4', teacher: 'Петров П.П.', semester: '5 семестр', type: GradeType.gradedPass),
      Grade(subject: 'Безопасность', grade: 'Н', teacher: 'Сидоров С.С.', semester: '5 семестр', type: GradeType.passFail), // академ. долг

      // Семестр 6
      Grade(subject: 'Машинное обучение', grade: '5', teacher: 'Иванов И.И.', semester: '6 семестр', type: GradeType.exam),
      Grade(subject: 'Параллельные вычисления', grade: '4', teacher: 'Петров П.П.', semester: '6 семестр', type: GradeType.gradedPass),
      Grade(subject: 'Системное программирование', grade: 'З', teacher: 'Сидоров С.С.', semester: '6 семестр', type: GradeType.passFail),
    ];
  }
}
