import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/student.dart';

class StudentService {
  static const String baseUrl = 'http://192.168.1.138:8080/api/students';

  static Future<Student> fetchStudent(int studentId) async {
    final response = await http.get(Uri.parse('$baseUrl/$studentId'));

    if (response.statusCode == 200) {
      return Student.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Не удалось загрузить данные студента');
    }
  }
}
