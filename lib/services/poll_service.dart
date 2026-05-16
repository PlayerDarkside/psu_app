import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/poll.dart';
import 'api_service.dart';

class PollService {
  static const Duration _requestTimeout = Duration(seconds: 8);

  static Future<List<Poll>> fetchPolls({int? userId}) async {
    final uri = Uri.parse('${ApiService.baseUrl}/polls').replace(
      queryParameters: userId == null ? null : {'userId': userId.toString()},
    );

    final response = await http.get(uri).timeout(_requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Ошибка загрузки опросов: ${response.statusCode}');
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) {
      return [];
    }

    final polls = decoded
        .whereType<Map>()
        .map((json) => Poll.fromJson(Map<String, dynamic>.from(json)))
        .where((poll) => poll.question.trim().isNotEmpty)
        .where((poll) => poll.options.length >= 2)
        .toList();

    polls.sort((a, b) => b.date.compareTo(a.date));
    return polls;
  }

  static Future<Poll> createPoll({
    required String question,
    required List<String> options,
    required int authorId,
    required String authorName,
    required String authorRole,
    bool anonymous = true,
    DateTime? expiresAt,
  }) async {
    final normalizedOptions = options
        .map((option) => option.trim())
        .where((option) => option.isNotEmpty)
        .toSet()
        .toList();

    final response = await http
        .post(
          Uri.parse('${ApiService.baseUrl}/polls'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'question': question.trim(),
            'options': normalizedOptions,
            'authorId': authorId,
            'authorName': authorName.trim(),
            'authorRole': authorRole.trim(),
            'anonymous': anonymous,
            'expiresAt': expiresAt?.toIso8601String(),
          }),
        )
        .timeout(_requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Ошибка публикации опроса: ${response.statusCode}');
    }

    if (response.body.trim().isEmpty) {
      return Poll.create(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        question: question.trim(),
        options: normalizedOptions,
        date: DateTime.now(),
        authorId: authorId,
        authorName: authorName.trim(),
        authorRole: authorRole.trim(),
        anonymous: anonymous,
        expiresAt: expiresAt,
      );
    }

    return Poll.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  static Future<Poll> updatePoll({
    required String pollId,
    required String question,
    required List<String> options,
    required int requesterId,
    required bool anonymous,
    DateTime? expiresAt,
  }) async {
    final normalizedOptions = options
        .map((option) => option.trim())
        .where((option) => option.isNotEmpty)
        .toSet()
        .toList();

    final response = await http
        .put(
          Uri.parse('${ApiService.baseUrl}/polls/$pollId'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'question': question.trim(),
            'options': normalizedOptions,
            'requesterId': requesterId,
            'anonymous': anonymous,
            'expiresAt': expiresAt?.toIso8601String(),
          }),
        )
        .timeout(_requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Ошибка обновления опроса: ${response.statusCode}');
    }

    return Poll.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  static Future<Poll?> vote({
    required String pollId,
    required String option,
    required int userId,
  }) async {
    final response = await http
        .post(
          Uri.parse('${ApiService.baseUrl}/polls/$pollId/vote'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'userId': userId, 'option': option}),
        )
        .timeout(_requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Ошибка голосования: ${response.statusCode}');
    }

    return Poll.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  static Future<void> deletePoll({
    required String pollId,
    required int requesterId,
  }) async {
    final uri = Uri.parse(
      '${ApiService.baseUrl}/polls/$pollId',
    ).replace(queryParameters: {'requesterId': requesterId.toString()});
    final response = await http.delete(uri).timeout(_requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Ошибка удаления опроса: ${response.statusCode}');
    }
  }
}
