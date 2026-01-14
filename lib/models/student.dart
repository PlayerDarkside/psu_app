class Student {
  final int id;
  final String name;
  final String faculty;
  final int course;
  final String groupName;
  final String email;
  final String avatarUrl;

  Student({
    required this.id,
    required this.name,
    required this.faculty,
    required this.course,
    required this.groupName,
    required this.email,
    required this.avatarUrl,
  });

  factory Student.fromJson(Map<String, dynamic> json) {
    return Student(
      id: json['id'],
      name: json['name'],
      faculty: json['faculty'] ?? '',
      course: json['course'] is int ? json['course'] : int.tryParse(json['course'].toString()) ?? 0,
      groupName: json['groupName'] ?? '',
      email: json['email'] ?? '',
      avatarUrl: json['avatarUrl'] ?? 'https://via.placeholder.com/150',
    );
  }
}
