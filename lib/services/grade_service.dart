import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/grade.dart';

class GradeService {
  static const String baseUrl = 'http://192.168.1.138:8080/api';

  static Future<List<Grade>> fetchGrades(int studentId) async {
    final response = await http.get(Uri.parse('$baseUrl/grades/$studentId'));

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => Grade.fromJson(json)).toList();
    } else {
      throw Exception('Не удалось загрузить оценки');
    }
  }
}
