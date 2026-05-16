import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/announcement.dart';
import '../models/forum_post.dart';
import '../models/interest_group.dart';
import '../models/user.dart';
import 'api_service.dart';

class AdminService {
  static const Duration _requestTimeout = Duration(seconds: 8);
  static const Duration _interestGroupRequestTimeout = Duration(seconds: 25);

  static Future<List<User>> fetchUsers({required int requesterId}) async {
    final response = await http
        .get(
          Uri.parse(
            '${ApiService.baseUrl}/admin/users?requesterId=$requesterId',
          ),
        )
        .timeout(_requestTimeout);

    _ensureSuccess(response, 'Ошибка загрузки пользователей');

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) {
      return [];
    }

    return decoded
        .whereType<Map>()
        .map((json) => User.fromJson(Map<String, dynamic>.from(json)))
        .toList();
  }

  static Future<User> registerUser({
    required int requesterId,
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    final response = await http
        .post(
          Uri.parse(
            '${ApiService.baseUrl}/admin/users?requesterId=$requesterId',
          ),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'name': name.trim(),
            'email': email.trim(),
            'password': password,
            'role': role,
          }),
        )
        .timeout(_requestTimeout);

    _ensureSuccess(response, 'Ошибка регистрации пользователя');
    return User.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  static Future<Announcement> updateAnnouncement({
    required String announcementId,
    required int requesterId,
    required String title,
    required String description,
  }) async {
    final response = await http
        .put(
          Uri.parse('${ApiService.baseUrl}/announcements/$announcementId'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'requesterId': requesterId,
            'title': title.trim(),
            'description': description.trim(),
            'audience': 'ALL',
          }),
        )
        .timeout(_requestTimeout);

    _ensureSuccess(response, 'Ошибка обновления объявления');
    return Announcement.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  static Future<void> deleteAnnouncement({
    required String announcementId,
    required int requesterId,
  }) async {
    final response = await http
        .delete(
          Uri.parse(
            '${ApiService.baseUrl}/announcements/$announcementId'
            '?requesterId=$requesterId',
          ),
        )
        .timeout(_requestTimeout);

    _ensureSuccess(response, 'Ошибка удаления объявления');
  }

  static Future<ForumPost> updateForumPost({
    required int postId,
    required int requesterId,
    required String title,
    required String content,
    required String topic,
  }) async {
    final response = await http
        .put(
          Uri.parse('${ApiService.baseUrl}/forum/$postId'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'requesterId': requesterId,
            'title': title.trim(),
            'content': content.trim(),
            'topic': topic.trim(),
          }),
        )
        .timeout(_requestTimeout);

    _ensureSuccess(response, 'Ошибка обновления поста');
    return ForumPost.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  static Future<void> deleteForumPost({
    required int postId,
    required int requesterId,
  }) async {
    final response = await http
        .delete(
          Uri.parse(
            '${ApiService.baseUrl}/forum/$postId?requesterId=$requesterId',
          ),
        )
        .timeout(_requestTimeout);

    _ensureSuccess(response, 'Ошибка удаления поста');
  }

  static Future<InterestGroup> createInterestGroup({
    required int requesterId,
    required String description,
    required String linkUrl,
  }) async {
    final response = await http
        .post(
          Uri.parse(
            '${ApiService.baseUrl}/interest-groups?requesterId=$requesterId',
          ),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(_interestGroupBody(
            description: description,
            linkUrl: linkUrl,
          )),
        )
        .timeout(_interestGroupRequestTimeout);

    _ensureSuccess(response, 'Ошибка создания группы');
    return InterestGroup.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  static Future<InterestGroup> updateInterestGroup({
    required int groupId,
    required int requesterId,
    required String description,
    required String linkUrl,
  }) async {
    final response = await http
        .put(
          Uri.parse(
            '${ApiService.baseUrl}/interest-groups/$groupId'
            '?requesterId=$requesterId',
          ),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(_interestGroupBody(
            description: description,
            linkUrl: linkUrl,
          )),
        )
        .timeout(_interestGroupRequestTimeout);

    _ensureSuccess(response, 'Ошибка обновления группы');
    return InterestGroup.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  static Future<void> deleteInterestGroup({
    required int groupId,
    required int requesterId,
  }) async {
    final response = await http
        .delete(
          Uri.parse(
            '${ApiService.baseUrl}/interest-groups/$groupId'
            '?requesterId=$requesterId',
          ),
        )
        .timeout(_requestTimeout);

    _ensureSuccess(response, 'Ошибка удаления группы');
  }

  static Map<String, dynamic> _interestGroupBody({
    required String description,
    required String linkUrl,
  }) {
    return {
      'description': description.trim(),
      'linkUrl': linkUrl.trim(),
    };
  }

  static void _ensureSuccess(http.Response response, String message) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('$message: ${response.statusCode}');
    }
  }
}
