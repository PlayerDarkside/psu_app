class StudentProfile {
  final int id;
  final String faculty;
  final int course;
  final String groupName;
  final String avatarUrl;

  StudentProfile({
    required this.id,
    required this.faculty,
    required this.course,
    required this.groupName,
    required this.avatarUrl,
  });

  factory StudentProfile.fromJson(Map<String, dynamic> json) {
    return StudentProfile(
      id: json['id'],
      faculty: json['faculty'] ?? '',
      course: json['course'] ?? 0,
      groupName: json['groupName'] ?? '',
      avatarUrl: json['avatarUrl'] ?? '',
    );
  }
}