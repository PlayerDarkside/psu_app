import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/interest_group.dart';
import 'api_service.dart';

class InterestGroupService {
  static const Duration _requestTimeout = Duration(seconds: 8);

  static Future<List<InterestGroup>> fetchGroups() async {
    final response = await http
        .get(Uri.parse('${ApiService.baseUrl}/interest-groups'))
        .timeout(_requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Ошибка загрузки групп: ${response.statusCode}');
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) {
      return [];
    }

    return decoded
        .whereType<Map>()
        .map((json) => InterestGroup.fromJson(Map<String, dynamic>.from(json)))
        .where((group) => group.name.trim().isNotEmpty)
        .toList();
  }
}
