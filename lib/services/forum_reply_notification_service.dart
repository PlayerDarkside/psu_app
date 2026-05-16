import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/forum_comment.dart';
import '../models/forum_post.dart';
import '../models/user.dart';
import 'api_service.dart';
import 'notification_service.dart';

class ForumReplyNotificationService {
  static const Duration _pollInterval = Duration(seconds: 45);
  static const String _storageKeyPrefix = 'forum_last_comment_ids_';

  static Timer? _timer;
  static User? _user;
  static bool _isChecking = false;
  static Map<int, int> _lastCommentIds = {};

  static Future<void> start(User user) async {
    if (_user?.id == user.id && _timer?.isActive == true) {
      return;
    }

    stop();

    _user = user;
    _lastCommentIds = await _loadLastCommentIds(user.id);

    await _checkForReplies(notifyAboutNewReplies: false);
    _timer = Timer.periodic(_pollInterval, (_) {
      _checkForReplies();
    });
  }

  static void stop() {
    _timer?.cancel();
    _timer = null;
    _user = null;
    _isChecking = false;
    _lastCommentIds = {};
  }

  static Future<void> checkNow() async {
    await _checkForReplies();
  }

  static Future<void> _checkForReplies({
    bool notifyAboutNewReplies = true,
  }) async {
    final user = _user;
    if (user == null || _isChecking) return;

    _isChecking = true;

    try {
      final posts = await ApiService.getForumPosts();

      for (final post in posts) {
        final comments = await ApiService.getForumComments(post.id);
        await _handleThreadComments(
          user: user,
          post: post,
          comments: comments,
          notifyAboutNewReplies: notifyAboutNewReplies,
        );
      }

      await _saveLastCommentIds(user.id, _lastCommentIds);
    } finally {
      _isChecking = false;
    }
  }

  static Future<void> _handleThreadComments({
    required User user,
    required ForumPost post,
    required List<ForumComment> comments,
    required bool notifyAboutNewReplies,
  }) async {
    if (comments.isEmpty) return;

    final latestCommentId = comments
        .map((comment) => comment.id)
        .reduce((a, b) => a > b ? a : b);
    final previousCommentId = _lastCommentIds[post.id];

    if (previousCommentId == null) {
      _lastCommentIds[post.id] = latestCommentId;
      return;
    }

    final newComments =
        comments.where((comment) => comment.id > previousCommentId).toList()
          ..sort((a, b) => a.id.compareTo(b.id));

    if (notifyAboutNewReplies) {
      for (final comment in newComments) {
        if (comment.authorName.trim() == user.name.trim()) continue;

        await NotificationService.showForumReplyNotification(
          threadId: post.id,
          commentId: comment.id,
          threadTitle: post.title,
          authorName: comment.authorName,
          content: _shorten(comment.content),
        );
      }
    }

    _lastCommentIds[post.id] = latestCommentId;
  }

  static Future<Map<int, int>> _loadLastCommentIds(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    final rawValue = prefs.getString('$_storageKeyPrefix$userId');

    if (rawValue == null) return {};

    try {
      final decoded = jsonDecode(rawValue);
      if (decoded is! Map<String, dynamic>) return {};

      return decoded.map(
        (key, value) => MapEntry(
          int.tryParse(key) ?? 0,
          value is int ? value : int.tryParse(value.toString()) ?? 0,
        ),
      )..removeWhere((key, value) => key <= 0 || value <= 0);
    } catch (_) {
      return {};
    }
  }

  static Future<void> _saveLastCommentIds(
    int userId,
    Map<int, int> value,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final encodedValue = value.map(
      (key, itemValue) => MapEntry(key.toString(), itemValue),
    );

    await prefs.setString(
      '$_storageKeyPrefix$userId',
      jsonEncode(encodedValue),
    );
  }

  static String _shorten(String value) {
    const maxLength = 120;
    final normalized = value.trim().replaceAll(RegExp(r'\s+'), ' ');

    if (normalized.length <= maxLength) {
      return normalized;
    }

    return '${normalized.substring(0, maxLength - 3)}...';
  }
}
