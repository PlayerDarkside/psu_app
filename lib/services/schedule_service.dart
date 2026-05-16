import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/lesson.dart';

class ApiService {
  static const String baseUrl = 'http://192.168.1.138:8080/api';

  // Расписание группы
  static Future<List<Lesson>> getGroupSchedule(String group) async {
    final url = Uri.parse('$baseUrl/schedule/group/$group');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final List data = jsonDecode(response.body);
      return data.map((e) => Lesson.fromJson(e)).toList();
    } else {
      return [];
    }
  }

  // Расписание преподавателя
  static Future<List<Lesson>> getTeacherSchedule(String teacher) async {
    final url = Uri.parse('$baseUrl/schedule/teacher/$teacher');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final List data = jsonDecode(response.body);
      return data.map((e) => Lesson.fromJson(e)).toList();
    } else {
      return [];
    }
  }
}
