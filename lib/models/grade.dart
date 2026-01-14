class Grade {
  final String subject;
  final String grade;
  final int semester;
  final String examType; // "экзамен" или "зачёт"

  Grade({
    required this.subject,
    required this.grade,
    required this.semester,
    required this.examType,
  });

  factory Grade.fromJson(Map<String, dynamic> json) {
    return Grade(
      subject: json['subject'] ?? '',
      grade: json['grade'] ?? '',
      semester: json['semester'] ?? 0,
      examType: json['examType'] ?? '',
    );
  }
}
