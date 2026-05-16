import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/student.dart';

class AuthService {
  static const baseUrl = 'http://192.168.1.138:8080/api';

  static Future<Student?> login(String email, String password) async {
    try {
      final url = Uri.parse('$baseUrl/auth/login');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      );

      if (response.statusCode == 200) {
        return Student.fromJson(jsonDecode(response.body));
      } else if (response.statusCode == 401) {
        return null;
      } else {
        throw Exception('Ошибка сервера: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Ошибка при запросе: $e');
      return null;
    }
  }
}
