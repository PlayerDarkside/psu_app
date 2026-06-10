import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/announcement.dart';
import 'api_service.dart';

class AnnouncementService {
  static const Duration _requestTimeout = Duration(seconds: 8);

  static Future<List<Announcement>> fetchAnnouncements({int? userId}) async {
    final uri = Uri.parse('${ApiService.baseUrl}/announcements').replace(
      queryParameters: userId == null ? null : {'userId': userId.toString()},
    );

    final response = await http.get(uri).timeout(_requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Ошибка загрузки объявлений: ${response.statusCode}');
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) {
      return [];
    }

    final announcements = decoded
        .whereType<Map>()
        .map((json) => Announcement.fromJson(Map<String, dynamic>.from(json)))
        .where((announcement) => announcement.title.trim().isNotEmpty)
        .toList();

    announcements.sort((a, b) => b.date.compareTo(a.date));
    return announcements;
  }

  static Future<Announcement> createAnnouncement({
    required String title,
    required String description,
    required int authorId,
    required String authorName,
    required String authorRole,
    required String audience,
    String? targetGroupName,
    List<String> imageUrls = const [],
    List<String> attachmentUrls = const [],
    bool pinned = false,
    DateTime? expiresAt,
  }) async {
    final response = await http
        .post(
          Uri.parse('${ApiService.baseUrl}/announcements'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'title': title.trim(),
            'description': description.trim(),
            'authorId': authorId,
            'authorName': authorName.trim(),
            'authorRole': authorRole.trim(),
            'audience': audience,
            'targetGroupName': targetGroupName,
            'imageUrls': imageUrls,
            'attachmentUrls': attachmentUrls,
            'pinned': pinned,
            'expiresAt': expiresAt?.toIso8601String(),
          }),
        )
        .timeout(_requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Ошибка публикации объявления: ${response.statusCode}');
    }

    if (response.body.trim().isEmpty) {
      return Announcement(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: title.trim(),
        description: description.trim(),
        date: DateTime.now(),
        authorName: authorName.trim(),
        authorRole: authorRole.trim(),
        audience: audience,
        targetGroupName: targetGroupName,
        imageUrls: imageUrls,
        attachmentUrls: attachmentUrls,
        pinned: pinned,
        expiresAt: expiresAt,
      );
    }

    return Announcement.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  static Future<Announcement> updateAnnouncement({
    required String id,
    required String title,
    required String description,
    required int requesterId,
    required String audience,
    String? targetGroupName,
    List<String> imageUrls = const [],
    List<String> attachmentUrls = const [],
    bool pinned = false,
    DateTime? expiresAt,
  }) async {
    final response = await http
        .put(
          Uri.parse('${ApiService.baseUrl}/announcements/$id'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'title': title.trim(),
            'description': description.trim(),
            'requesterId': requesterId,
            'audience': audience,
            'targetGroupName': targetGroupName,
            'imageUrls': imageUrls,
            'attachmentUrls': attachmentUrls,
            'pinned': pinned,
            'expiresAt': expiresAt?.toIso8601String(),
          }),
        )
        .timeout(_requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Ошибка обновления объявления: ${response.statusCode}');
    }

    return Announcement.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  static Future<void> deleteAnnouncement({
    required String id,
    required int requesterId,
  }) async {
    final uri = Uri.parse(
      '${ApiService.baseUrl}/announcements/$id',
    ).replace(queryParameters: {'requesterId': requesterId.toString()});
    final response = await http.delete(uri).timeout(_requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Ошибка удаления объявления: ${response.statusCode}');
    }
  }

  static Future<bool> reportAnnouncement({
    required String id,
    required int reporterId,
    required String reporterName,
    required String reason,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('${ApiService.baseUrl}/announcements/$id/reports'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'reporterId': reporterId,
              'reporterName': reporterName,
              'reason': reason,
            }),
          )
          .timeout(_requestTimeout);

      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  static Future<String> uploadAnnouncementImage({
    required String fileName,
    required Uint8List bytes,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiService.baseUrl}/announcements/images'),
    );
    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: fileName),
    );

    final streamedResponse = await request.send().timeout(_requestTimeout);
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Ошибка загрузки изображения: ${response.statusCode}');
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is Map && decoded['url'] != null) {
      return decoded['url'].toString();
    }
    throw Exception('Сервер не вернул ссылку на изображение');
  }
}
