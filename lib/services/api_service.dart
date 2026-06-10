import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:psu_app/models/forum_comment.dart';
import 'package:psu_app/models/student_profile.dart';
import 'package:psu_app/models/teacher_profile.dart';
import '../models/student.dart';
import '../models/grade.dart';
import '../models/lesson.dart';
import '../models/institute.dart';
import '../dto/group_section.dart';
import '../models/user.dart';
import '../models/forum_post.dart';
import '../models/forum_topic.dart';

class ScheduleSyncInfo {
  final String status;
  final String message;
  final DateTime? lastContentUpdateAt;
  final DateTime? finishedAt;
  final int changedGroupsCount;
  final int failedGroupsCount;

  const ScheduleSyncInfo({
    required this.status,
    required this.message,
    required this.lastContentUpdateAt,
    required this.finishedAt,
    required this.changedGroupsCount,
    required this.failedGroupsCount,
  });

  factory ScheduleSyncInfo.fromJson(Map<String, dynamic> json) {
    return ScheduleSyncInfo(
      status: json['status']?.toString() ?? 'idle',
      message: json['message']?.toString() ?? '',
      lastContentUpdateAt: _parseDate(json['lastContentUpdateAt']),
      finishedAt: _parseDate(json['finishedAt']),
      changedGroupsCount: _parseInt(json['changedGroupsCount']),
      failedGroupsCount: _parseInt(json['failedGroupsCount']),
    );
  }

  static DateTime? _parseDate(Object? value) {
    if (value == null || value.toString().trim().isEmpty) {
      return null;
    }

    return DateTime.tryParse(value.toString());
  }

  static int _parseInt(Object? value) {
    if (value is int) {
      return value;
    }

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}

class ApiService {
  static const String baseUrl = 'http://192.168.1.138:8080/api';
  static const Duration _forumRequestTimeout = Duration(seconds: 8);
  static const Duration _forumUploadTimeout = Duration(seconds: 30);
  static const Duration _scheduleSyncTimeout = Duration(minutes: 10);

  static String resolveResourceUrl(String url) {
    final trimmedUrl = url.trim();
    if (trimmedUrl.isEmpty) return trimmedUrl;

    final baseUri = Uri.parse(baseUrl);
    final parsedUri = Uri.tryParse(trimmedUrl);
    if (parsedUri == null) return trimmedUrl;

    if (!parsedUri.hasScheme) {
      return baseUri.resolve(trimmedUrl).toString();
    }

    if (parsedUri.host == 'localhost' || parsedUri.host == '127.0.0.1') {
      return parsedUri
          .replace(
            scheme: baseUri.scheme,
            host: baseUri.host,
            port: baseUri.hasPort ? baseUri.port : null,
          )
          .toString();
    }

    return trimmedUrl;
  }

  static String resolveDownloadUrl(String url) {
    final uri = Uri.parse(resolveResourceUrl(url));
    return uri
        .replace(queryParameters: {...uri.queryParameters, 'download': 'true'})
        .toString();
  }

  // ================== АВТОРИЗАЦИЯ ==================
  static Future<User?> login(String email, String password) async {
    final url = Uri.parse('$baseUrl/auth/login');

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );

    if (response.statusCode == 200) {
      return User.fromJson(jsonDecode(response.body));
    }

    return null;
  }

  static Future<Student?> getStudent(int id) async {
    final url = Uri.parse('$baseUrl/students/$id');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      return Student.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
    }

    return null;
  }

  static Future<List<Grade>> getGrades(int studentId) async {
    final url = Uri.parse('$baseUrl/grades/$studentId');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final List data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((json) => Grade.fromJson(json)).toList();
    }

    return [];
  }

  // ================== РАСПИСАНИЕ ==================

  static Future<List<String>> getGroups({String form = 'all'}) async {
    return getAllGroups();
  }

  static Future<List<String>> getAllGroups() async {
    final url = Uri.parse('$baseUrl/schedule/groups/site');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final List data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((e) => e.toString()).toList();
    }

    throw Exception('Ошибка загрузки групп: ${response.statusCode}');
  }

  static Future<List<String>> getFullTimeGroups() async {
    final url = Uri.parse('$baseUrl/schedule/groups/full-time');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final List data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((e) => e.toString()).toList();
    }

    return [];
  }

  static Future<List<String>> getPartTimeGroups() async {
    final url = Uri.parse('$baseUrl/schedule/groups/part-time');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final List data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((e) => e.toString()).toList();
    }

    return [];
  }

  // ================== ПОИСК ==================

  static Future<List<String>> searchGroups(String query) async {
    final url = Uri.parse(
      '$baseUrl/schedule/groups/search?q=${Uri.encodeComponent(query)}',
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final List data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((e) => e.toString()).toList();
    }

    return [];
  }

  static Future<List<Lesson>> getGroupSchedule(String groupName) async {
    final encodedGroup = Uri.encodeComponent(groupName);

    final url = Uri.parse('$baseUrl/schedule/group/site/$encodedGroup');

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final List data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((e) => Lesson.fromJson(e)).toList();
    }

    throw Exception('Ошибка загрузки расписания: ${response.statusCode}');
  }

  static Future<List<Lesson>> getTeacherSchedule(String teacherName) async {
    final url = Uri.parse(
      '$baseUrl/schedule/teacher/site?name=${Uri.encodeComponent(teacherName)}',
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final List data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((e) => Lesson.fromJson(e)).toList();
    }

    throw Exception(
      'Ошибка загрузки расписания преподавателя: ${response.statusCode}',
    );
  }

  static Future<List<String>> getAllTeachers() async {
    final url = Uri.parse('$baseUrl/schedule/teachers');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final List data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((e) => e.toString()).toList();
    }

    return [];
  }

  static Future<List<String>> searchTeachers(String query) async {
    final url = Uri.parse(
      '$baseUrl/schedule/teachers/search?q=${Uri.encodeComponent(query)}',
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final List data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((e) => e.toString()).toList();
    }

    return [];
  }

  // ================== МЕНЮ РАСПИСАНИЯ ==================

  static Future<List<String>> getScheduleSections() async {
    final url = Uri.parse('$baseUrl/schedule/sections');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final List data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((e) => e.toString()).toList();
    }

    return [];
  }

  static Future<DateTime?> getLastScheduleContentUpdate() async {
    final status = await getScheduleSyncInfo();
    return status.lastContentUpdateAt;
  }

  static Future<ScheduleSyncInfo> getScheduleSyncInfo() async {
    final url = Uri.parse('$baseUrl/schedule/sync/status');
    final response = await http.get(url).timeout(_forumRequestTimeout);

    if (response.statusCode != 200) {
      throw Exception('Schedule sync status failed: ${response.statusCode}');
    }

    final Map<String, dynamic> data = jsonDecode(
      utf8.decode(response.bodyBytes),
    );
    return ScheduleSyncInfo.fromJson(data);
  }

  static Future<ScheduleSyncInfo> syncScheduleNow() async {
    final url = Uri.parse('$baseUrl/schedule/sync');
    final response = await http.post(url).timeout(_scheduleSyncTimeout);

    if (response.statusCode != 200) {
      throw Exception('Schedule sync failed: ${response.statusCode}');
    }

    final Map<String, dynamic> data = jsonDecode(
      utf8.decode(response.bodyBytes),
    );
    return ScheduleSyncInfo.fromJson(data);
  }

  static Future<List<String>> getFullTimeInstitutes() async {
    final url = Uri.parse('$baseUrl/schedule/institutes/full-time');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final List data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((e) => e.toString()).toList();
    }

    return [];
  }

  static Future<List<String>> getPartTimeInstitutes() async {
    final url = Uri.parse('$baseUrl/schedule/institutes/part-time');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final List data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((e) => e.toString()).toList();
    }

    return [];
  }

  static Future<List<Institute>> getInstitutes(String form) async {
    final url = Uri.parse('$baseUrl/schedule/institutes/$form');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final List data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((e) => Institute.fromJson(e)).toList();
    }

    return [];
  }

  static Future<List<GroupSection>> getInstituteGroups(
    String instituteUrl,
  ) async {
    final url = Uri.parse(
      '$baseUrl/schedule/institutes/groups?url=${Uri.encodeComponent(instituteUrl)}',
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final List data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((e) => GroupSection.fromJson(e)).toList();
    }

    return [];
  }

  static Future<StudentProfile?> getStudentProfile(int userId) async {
    final url = Uri.parse('$baseUrl/student-profiles/user/$userId');

    final response = await http.get(url);

    if (response.statusCode == 200) {
      return StudentProfile.fromJson(jsonDecode(response.body));
    }

    return null;
  }

  static Future<TeacherProfile?> getTeacherProfile(int userId) async {
    final url = Uri.parse('$baseUrl/teacher-profiles/user/$userId');

    final response = await http.get(url);

    if (response.statusCode == 200 && response.body.trim().isNotEmpty) {
      return TeacherProfile.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    }

    return null;
  }

  static Future<User?> getUserById(int userId) async {
    final response = await http
        .get(Uri.parse('$baseUrl/users/$userId'))
        .timeout(_forumRequestTimeout);

    if (response.statusCode == 200 && response.body.trim().isNotEmpty) {
      return User.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    }

    return null;
  }

  static Future<bool> updatePushToken({
    required int userId,
    required String pushToken,
  }) async {
    final url = Uri.parse('$baseUrl/users/$userId/push-token');

    try {
      final response = await http
          .put(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'pushToken': pushToken}),
          )
          .timeout(_forumRequestTimeout);

      final success = response.statusCode >= 200 && response.statusCode < 300;
      debugPrint(
        'Push token update ${success ? 'succeeded' : 'failed'}: '
        '${response.statusCode} ${response.body}',
      );
      return success;
    } on TimeoutException catch (error) {
      debugPrint('Push token update timed out for $url: $error');
      return false;
    } catch (error, stackTrace) {
      debugPrint('Push token update failed for $url: $error');
      debugPrintStack(stackTrace: stackTrace);
      return false;
    }
  }

  static Future<String> uploadUserAvatar({
    required int userId,
    required int requesterId,
    required String fileName,
    required Uint8List bytes,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/users/$userId/avatar?requesterId=$requesterId'),
    );
    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: fileName),
    );

    final streamedResponse = await request.send().timeout(_forumUploadTimeout);
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Avatar upload failed: ${response.statusCode}');
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is Map && decoded['url'] != null) {
      return decoded['url'].toString();
    }
    throw Exception('Avatar upload response has no url');
  }

  static Future<bool> resetUserPassword({
    required int userId,
    required int requesterId,
    required String newPassword,
  }) async {
    final response = await http
        .put(
          Uri.parse('$baseUrl/users/$userId/password'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'requesterId': requesterId,
            'newPassword': newPassword,
          }),
        )
        .timeout(_forumRequestTimeout);

    return response.statusCode >= 200 && response.statusCode < 300;
  }

  // ================== ФОРУМ ==================

  static Future<List<ForumPost>> getForumPosts({String? topic}) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/forum'))
          .timeout(_forumRequestTimeout);

      if (response.statusCode == 200) {
        final List data = jsonDecode(utf8.decode(response.bodyBytes));
        final posts = data.map((e) => ForumPost.fromJson(e)).toList();

        if (topic == null || topic == ForumTopics.all) {
          return posts;
        }

        return posts.where((post) => post.topics.contains(topic)).toList();
      }
    } on TimeoutException {
      return [];
    } catch (_) {
      return [];
    }

    return [];
  }

  static Future<List<String>> getForumTopics() async {
    final posts = await getForumPosts();
    final usedTopics = posts.expand((post) => post.topics).toSet();
    final visibleTopics = ForumTopics.categories
        .where(usedTopics.contains)
        .toList();

    return [ForumTopics.all, ...visibleTopics];
  }

  static Future<List<ForumPost>> getMyForumModerationPosts({
    required int authorId,
  }) async {
    try {
      final response = await http
          .get(
            Uri.parse(
              '$baseUrl/forum/mine/moderation',
            ).replace(queryParameters: {'authorId': authorId.toString()}),
          )
          .timeout(_forumRequestTimeout);

      if (response.statusCode == 200) {
        final List data = jsonDecode(utf8.decode(response.bodyBytes));
        return data.map((e) => ForumPost.fromJson(e)).toList();
      }
    } catch (_) {
      return [];
    }

    return [];
  }

  static Future<ForumPost?> createForumPost({
    required String title,
    required String content,
    required List<String> topics,
    required String authorName,
    required int authorId,
    List<String> imageUrls = const [],
  }) async {
    final normalizedTopics = ForumTopics.normalizeMany(topics);

    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/forum'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'title': title,
              'content': content,
              'topic': normalizedTopics.join(', '),
              'authorName': authorName,
              'authorId': authorId,
              'imageUrls': imageUrls,
            }),
          )
          .timeout(_forumRequestTimeout);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return ForumPost.fromJson(
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
        );
      }
    } on TimeoutException {
      return null;
    } catch (_) {
      return null;
    }

    return null;
  }

  static Future<bool> reportForumPost({
    required int postId,
    required int reporterId,
    required String reporterName,
    required String reason,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/forum/$postId/reports'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'reporterId': reporterId,
              'reporterName': reporterName,
              'reason': reason,
            }),
          )
          .timeout(const Duration(seconds: 5));

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (error, stackTrace) {
      debugPrint('Forum post report failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      return false;
    }
  }

  static Future<bool> reportForumComment({
    required int commentId,
    required int reporterId,
    required String reporterName,
    required String reason,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/forum/comments/$commentId/reports'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'reporterId': reporterId,
              'reporterName': reporterName,
              'reason': reason,
            }),
          )
          .timeout(const Duration(seconds: 5));

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (error, stackTrace) {
      debugPrint('Forum comment report failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      return false;
    }
  }

  static Future<ForumPost?> updateForumPost({
    required int postId,
    required String title,
    required String content,
    required List<String> topics,
    required int requesterId,
    List<String> imageUrls = const [],
  }) async {
    final normalizedTopics = ForumTopics.normalizeMany(topics);

    try {
      final response = await http
          .put(
            Uri.parse('$baseUrl/forum/$postId'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'title': title,
              'content': content,
              'topic': normalizedTopics.join(', '),
              'requesterId': requesterId,
              'imageUrls': imageUrls,
            }),
          )
          .timeout(_forumRequestTimeout);

      if (response.statusCode == 200) {
        return ForumPost.fromJson(
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
        );
      }
    } catch (_) {
      return null;
    }

    return null;
  }

  static Future<List<ForumComment>> getForumComments(int postId) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/forum/comments/$postId'))
          .timeout(_forumRequestTimeout);

      if (response.statusCode == 200) {
        final List data = jsonDecode(utf8.decode(response.bodyBytes));
        return data.map((e) => ForumComment.fromJson(e)).toList();
      }
    } on TimeoutException {
      return [];
    } catch (_) {
      return [];
    }

    return [];
  }

  static Future<bool> createForumComment({
    required int postId,
    required String content,
    required String authorName,
    required int authorId,
    List<String> imageUrls = const [],
    int? replyToCommentId,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/forum/comments'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'postId': postId,
              'content': content,
              'authorName': authorName,
              'authorId': authorId,
              'imageUrls': imageUrls,
              'replyToCommentId': replyToCommentId,
            }),
          )
          .timeout(_forumRequestTimeout);

      return response.statusCode == 200 || response.statusCode == 201;
    } on TimeoutException {
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<ForumComment?> updateForumComment({
    required int commentId,
    required String content,
    required int requesterId,
    List<String> imageUrls = const [],
  }) async {
    try {
      final response = await http
          .put(
            Uri.parse('$baseUrl/forum/comments/$commentId'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'content': content,
              'requesterId': requesterId,
              'imageUrls': imageUrls,
            }),
          )
          .timeout(_forumRequestTimeout);

      if (response.statusCode == 200) {
        return ForumComment.fromJson(
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
        );
      }
    } catch (_) {
      return null;
    }

    return null;
  }

  static Future<String> uploadForumImage({
    required String fileName,
    required Uint8List bytes,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/forum/images'),
    );
    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: fileName),
    );

    final streamedResponse = await request.send().timeout(_forumUploadTimeout);
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Image upload failed: ${response.statusCode}');
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is Map && decoded['url'] != null) {
      return decoded['url'].toString();
    }
    throw Exception('Image upload response has no url');
  }
}
