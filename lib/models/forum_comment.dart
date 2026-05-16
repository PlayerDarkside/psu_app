class ForumComment {
  final int id;
  final int postId;
  final String content;
  final String authorName;
  final int? authorId;
  final String authorAvatarUrl;
  final String createdAt;
  final String? editedAt;
  final List<String> imageUrls;
  final int? replyToCommentId;
  final String? replyToAuthorName;
  final String? replyToContent;

  ForumComment({
    required this.id,
    required this.postId,
    required this.content,
    required this.authorName,
    this.authorId,
    this.authorAvatarUrl = '',
    required this.createdAt,
    this.editedAt,
    this.imageUrls = const [],
    this.replyToCommentId,
    this.replyToAuthorName,
    this.replyToContent,
  });

  factory ForumComment.fromJson(Map<String, dynamic> json) {
    return ForumComment(
      id: json['id'],
      postId: json['postId'],
      content: json['content'] ?? '',
      authorName: json['authorName'] ?? 'Студент',
      authorId: json['authorId'] is int
          ? json['authorId'] as int
          : int.tryParse(json['authorId']?.toString() ?? ''),
      authorAvatarUrl: json['authorAvatarUrl']?.toString() ?? '',
      createdAt: json['createdAt'] ?? '',
      editedAt: json['editedAt']?.toString(),
      imageUrls:
          (json['imageUrls'] as List? ?? json['image_urls'] as List? ?? [])
              .map((url) => url.toString())
              .where((url) => url.trim().isNotEmpty)
              .toList(),
      replyToCommentId: json['replyToCommentId'] is int
          ? json['replyToCommentId'] as int
          : int.tryParse(json['replyToCommentId']?.toString() ?? ''),
      replyToAuthorName: json['replyToAuthorName']?.toString(),
      replyToContent: json['replyToContent']?.toString(),
    );
  }
}
