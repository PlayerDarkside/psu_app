class Poll {
  final String id;
  final String question;
  final List<String> options;
  final Map<String, int> votes;
  final String? selectedOption;
  final DateTime date;
  final int? authorId;
  final String authorName;
  final String authorRole;
  final bool anonymous;
  final Map<String, List<String>> voters;
  final DateTime? expiresAt;

  const Poll({
    required this.id,
    required this.question,
    required this.options,
    required this.votes,
    this.selectedOption,
    required this.date,
    this.authorId,
    required this.authorName,
    required this.authorRole,
    this.anonymous = true,
    this.voters = const {},
    this.expiresAt,
  });

  factory Poll.create({
    required String id,
    required String question,
    required List<String> options,
    required DateTime date,
    int? authorId,
    required String authorName,
    required String authorRole,
    bool anonymous = true,
    DateTime? expiresAt,
  }) {
    return Poll(
      id: id,
      question: question,
      options: options,
      votes: {for (final option in options) option: 0},
      date: date,
      authorId: authorId,
      authorName: authorName,
      authorRole: authorRole,
      anonymous: anonymous,
      expiresAt: expiresAt,
    );
  }

  factory Poll.fromJson(Map<String, dynamic> json) {
    final options = (json['options'] as List? ?? [])
        .map((option) => option.toString())
        .where((option) => option.trim().isNotEmpty)
        .toList();
    final rawVotes = json['votes'] as Map? ?? {};
    final votes = {
      for (final option in options)
        option: int.tryParse(rawVotes[option]?.toString() ?? '') ?? 0,
    };
    final rawVoters = json['voters'] as Map? ?? {};
    final voters = {
      for (final option in options)
        option: (rawVoters[option] as List? ?? [])
            .map((name) => name.toString())
            .where((name) => name.trim().isNotEmpty)
            .toList(),
    };
    final parsedDate = _parseDate(
      json['date']?.toString() ??
          json['createdAt']?.toString() ??
          json['created_at']?.toString(),
    );

    return Poll(
      id: json['id']?.toString() ?? '',
      question: json['question']?.toString() ?? '',
      options: options,
      votes: votes,
      selectedOption: json['selectedOption']?.toString(),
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
      anonymous:
          json['anonymous'] != false &&
          json['anonymous']?.toString().toLowerCase() != 'false',
      voters: voters,
      expiresAt: _parseDate(
        json['expiresAt']?.toString() ?? json['expires_at']?.toString(),
      ),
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

  Poll copyWith({
    String? selectedOption,
    Map<String, int>? votes,
    Map<String, List<String>>? voters,
  }) {
    return Poll(
      id: id,
      question: question,
      options: options,
      votes: votes ?? this.votes,
      selectedOption: selectedOption ?? this.selectedOption,
      date: date,
      authorId: authorId,
      authorName: authorName,
      authorRole: authorRole,
      anonymous: anonymous,
      voters: voters ?? this.voters,
      expiresAt: expiresAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'question': question,
      'options': options,
      'votes': votes,
      'selectedOption': selectedOption,
      'date': date.toIso8601String(),
      'authorId': authorId,
      'authorName': authorName,
      'authorRole': authorRole,
      'anonymous': anonymous,
      'voters': voters,
      'expiresAt': expiresAt?.toIso8601String(),
    };
  }
}
