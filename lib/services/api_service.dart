import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/student.dart';
import '../models/grade.dart';
import '../models/lesson.dart';

class ApiService {
  static const String baseUrl = 'http://141.8.198.8:8080/api';

  // ================== АВТОРИЗАЦИЯ ==================
  static Future<Student?> login(String email, String password) async {
    final url = Uri.parse('$baseUrl/auth/login');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return Student.fromJson(data);
    } else {
      return null;
    }
  }

  static Future<Student?> getStudent(int id) async {
    final url = Uri.parse('$baseUrl/students/$id');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return Student.fromJson(data);
    } else {
      return null;
    }
  }

  static Future<List<Grade>> getGrades(int studentId) async {
    final url = Uri.parse('$baseUrl/grades/$studentId');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final List data = jsonDecode(response.body);
      return data.map((json) => Grade.fromJson(json)).toList();
    } else {
      return [];
    }
  }

  // ================== РАСПИСАНИЕ ==================

// Список всех групп
static Future<List<String>> getGroups() async {
  final url = Uri.parse('$baseUrl/groups');
  final response = await http.get(url);

  if (response.statusCode == 200) {
    final List data = jsonDecode(response.body);
    return data.cast<String>();
  } else {
    return [];
  }
}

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

  // ================== ПОИСК ==================

// Поиск групп
static Future<List<String>> searchGroups(String query) async {
  final url = Uri.parse('$baseUrl/groups/search?q=$query');
  final response = await http.get(url);

  if (response.statusCode == 200) {
    final List data = jsonDecode(response.body);
    return data.cast<String>();
  } else {
    return [];
  }
}

  // Поиск преподавателей по строке
  static Future<List<String>> searchTeachers(String query) async {
    final url = Uri.parse('$baseUrl/schedule/teachers/search?q=$query');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final List data = jsonDecode(response.body);
      return data.cast<String>();
    } else {
      return [];
    }
  }
  // Получение всех групп
static Future<List<String>> getAllGroups() async {
  final url = Uri.parse('$baseUrl/schedule/groups');
  final response = await http.get(url);

  if (response.statusCode == 200) {
    final List data = jsonDecode(response.body);
    return data.cast<String>();
  } else {
    return [];
  }
}

}
