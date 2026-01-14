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
      id: json['id'] as int,
      groupName: json['groupName'] as String,
      teacher: json['teacher'] as String,
      subject: json['subject'] as String,
      room: json['room'] as String,
      building: json['building'] != null ? json['building'].toString() : null,
      day: json['day'] as String,
      time: json['time'] as String,
      week: json['week'] is int ? json['week'] as int : int.parse(json['week'].toString()),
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
