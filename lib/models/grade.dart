enum GradeType {
  passFail,      
  gradedPass,    
  exam,          
}

class Grade {
  final String subject;
  final String grade; 
  final String teacher;
  final String semester;
  final GradeType type;

  Grade({
    required this.subject,
    required this.grade,
    required this.teacher,
    required this.semester,
    required this.type,
  });
}
