class Lesson {
  final String subject;
  final String teacher;
  final String time;
  final String group;
  final String room;
  final String building;
  final String day; 
  final int week;   
  final DateTime? date; 

  Lesson({
    required this.subject,
    required this.teacher,
    required this.time,
    required this.group,
    required this.room,
    required this.building,
    required this.day,
    required this.week,
    this.date,
  });
}
