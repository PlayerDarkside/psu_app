class Lesson {
  final int id;
  final String groupName;
  final String teacher;
  final String subject;
  final String room;
  final String? building; // может быть null
  final String day;
  final String time;
  final int week; // храним как int

  Lesson({
    required this.id,
    required this.groupName,
    required this.teacher,
    required this.subject,
    required this.room,
    this.building,
    required this.day,
    required this.time,
    required this.week,
  });

  // Конструктор из JSON
  factory Lesson.fromJson(Map<String, dynamic> json) {
  return Lesson(
    id: json['id'] ?? 0,
    groupName: json['groupName']?.toString() ?? '',
    teacher: json['teacher']?.toString() ?? '',
    subject: json['subject']?.toString() ?? '',
    room: json['room']?.toString() ?? '',
    building: json['building']?.toString(),
    day: json['day']?.toString() ?? '',
    time: json['time']?.toString() ?? '',
    week: json['week'] == null
        ? 0
        : int.tryParse(json['week'].toString()) ?? 0,
  );
}

  // Конвертация в JSON (если понадобится)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'groupName': groupName,
      'teacher': teacher,
      'subject': subject,
      'room': room,
      'building': building,
      'day': day,
      'time': time,
      'week': week,
    };
  }
}
