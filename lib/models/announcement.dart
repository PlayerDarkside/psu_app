class Announcement {
  final String id;
  final String title;
  final String description;
  final DateTime date;
  final int? authorId;
  final String authorName;
  final String authorRole;
  final String audience;
  final String? targetGroupName;
  final List<String> imageUrls;
  final List<String> attachmentUrls;
  final bool pinned;
  final DateTime? expiresAt;

  const Announcement({
    required this.id,
    required this.title,
    required this.description,
    required this.date,
    this.authorId,
    required this.authorName,
    required this.authorRole,
    this.audience = 'ALL',
    this.targetGroupName,
    this.imageUrls = const [],
    this.attachmentUrls = const [],
    this.pinned = false,
    this.expiresAt,
  });

  factory Announcement.fromJson(Map<String, dynamic> json) {
    final parsedDate = _parseDate(
      json['date']?.toString() ??
          json['createdAt']?.toString() ??
          json['created_at']?.toString(),
    );

    return Announcement(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description:
          json['description']?.toString() ?? json['content']?.toString() ?? '',
      date: parsedDate ?? DateTime.now(),
      authorId: json['authorId'] is int
          ? json['authorId'] as int
          : int.tryParse(
              json['authorId']?.toString() ??
                  json['author_id']?.toString() ??
                  '',
            ),
      authorName:
          json['authorName']?.toString() ??
          json['author_name']?.toString() ??
          '',
      authorRole:
          json['authorRole']?.toString() ??
          json['author_role']?.toString() ??
          '',
      audience: json['audience']?.toString() ?? 'ALL',
      targetGroupName:
          json['targetGroupName']?.toString() ??
          json['target_group_name']?.toString(),
      imageUrls:
          (json['imageUrls'] as List? ?? json['image_urls'] as List? ?? [])
              .map((url) => url.toString().trim())
              .where((url) => url.isNotEmpty)
              .toList(),
      attachmentUrls:
          (json['attachmentUrls'] as List? ??
                  json['attachment_urls'] as List? ??
                  [])
              .map((url) => url.toString().trim())
              .where((url) => url.isNotEmpty)
              .toList(),
      pinned:
          json['pinned'] == true ||
          json['pinned']?.toString().toLowerCase() == 'true',
      expiresAt: _parseDate(
        json['expiresAt']?.toString() ?? json['expires_at']?.toString(),
      ),
    );
  }

  Announcement copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? date,
    int? authorId,
    String? authorName,
    String? authorRole,
    String? audience,
    String? targetGroupName,
    List<String>? imageUrls,
    List<String>? attachmentUrls,
    bool? pinned,
    DateTime? expiresAt,
  }) {
    return Announcement(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      date: date ?? this.date,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      authorRole: authorRole ?? this.authorRole,
      audience: audience ?? this.audience,
      targetGroupName: targetGroupName ?? this.targetGroupName,
      imageUrls: imageUrls ?? this.imageUrls,
      attachmentUrls: attachmentUrls ?? this.attachmentUrls,
      pinned: pinned ?? this.pinned,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }

  static DateTime? _parseDate(String? rawDate) {
    if (rawDate == null || rawDate.isEmpty) {
      return null;
    }

    final parsedDate = DateTime.tryParse(rawDate);
    if (parsedDate == null) {
      return null;
    }

    return parsedDate.isUtc ? parsedDate.toLocal() : parsedDate;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'date': date.toIso8601String(),
      'authorId': authorId,
      'authorName': authorName,
      'authorRole': authorRole,
      'audience': audience,
      'targetGroupName': targetGroupName,
      'imageUrls': imageUrls,
      'attachmentUrls': attachmentUrls,
      'pinned': pinned,
      'expiresAt': expiresAt?.toIso8601String(),
    };
  }
}
