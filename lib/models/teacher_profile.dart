class TeacherProfile {
  final int id;
  final String department;
  final String position;
  final String avatarUrl;

  const TeacherProfile({
    required this.id,
    required this.department,
    required this.position,
    required this.avatarUrl,
  });

  factory TeacherProfile.fromJson(Map<String, dynamic> json) {
    return TeacherProfile(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      department: json['department']?.toString() ?? '',
      position: json['position']?.toString() ?? '',
      avatarUrl: json['avatarUrl']?.toString() ?? '',
    );
  }
}
