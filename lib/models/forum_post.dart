import 'forum_topic.dart';

class ForumPost {
  final int id;
  final String title;
  final String content;
  final List<String> topics;
  final String authorName;
  final int? authorId;
  final String authorAvatarUrl;
  final String createdAt;
  final String? editedAt;
  final List<String> imageUrls;
  final String moderationStatus;
  final String moderationReason;
  final int reportCount;

  String get topic => topics.first;

  ForumPost({
    required this.id,
    required this.title,
    required this.content,
    required this.topics,
    required this.authorName,
    this.authorId,
    this.authorAvatarUrl = '',
    required this.createdAt,
    this.editedAt,
    this.imageUrls = const [],
    this.moderationStatus = 'APPROVED',
    this.moderationReason = '',
    this.reportCount = 0,
  });

  factory ForumPost.fromJson(Map<String, dynamic> json) {
    return ForumPost(
      id: json['id'],
      title: json['title'] ?? '',
      content: json['content'] ?? '',
      topics: ForumTopics.normalizeMany(
        json['topics'],
        fallbackTopic: json['topic']?.toString(),
      ),
      authorName: json['authorName'] ?? 'Студент',
      authorId: json['authorId'] is int
          ? json['authorId'] as int
          : int.tryParse(json['authorId']?.toString() ?? ''),
      authorAvatarUrl: json['authorAvatarUrl']?.toString() ?? '',
      createdAt: json['createdAt'] ?? '',
      editedAt: json['editedAt']?.toString(),
      moderationStatus: json['moderationStatus']?.toString() ?? 'APPROVED',
      moderationReason: json['moderationReason']?.toString() ?? '',
      reportCount: json['reportCount'] is int
          ? json['reportCount'] as int
          : int.tryParse(json['reportCount']?.toString() ?? '') ?? 0,
      imageUrls:
          (json['imageUrls'] as List? ?? json['image_urls'] as List? ?? [])
              .map((url) => url.toString())
              .where((url) => url.trim().isNotEmpty)
              .toList(),
    );
  }

  ForumPost copyWith({
    int? id,
    String? title,
    String? content,
    List<String>? topics,
    String? authorName,
    int? authorId,
    String? authorAvatarUrl,
    String? createdAt,
    String? editedAt,
    List<String>? imageUrls,
    String? moderationStatus,
    String? moderationReason,
    int? reportCount,
  }) {
    return ForumPost(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      topics: topics ?? this.topics,
      authorName: authorName ?? this.authorName,
      authorId: authorId ?? this.authorId,
      authorAvatarUrl: authorAvatarUrl ?? this.authorAvatarUrl,
      createdAt: createdAt ?? this.createdAt,
      editedAt: editedAt ?? this.editedAt,
      imageUrls: imageUrls ?? this.imageUrls,
      moderationStatus: moderationStatus ?? this.moderationStatus,
      moderationReason: moderationReason ?? this.moderationReason,
      reportCount: reportCount ?? this.reportCount,
    );
  }
}
