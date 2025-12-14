class Poll {
  final String question;
  final List<String> options;
  final Map<String, int> votes;
  final String? selectedOption; 
  final DateTime date;

  Poll({
    required this.question,
    required this.options,
    Map<String, int>? votes,
    this.selectedOption,
    required this.date,
  }) : votes = votes ?? {for (var o in options) o: 0};

  Poll copyWith({String? selectedOption, Map<String, int>? votes}) {
    return Poll(
      question: question,
      options: options,
      votes: votes ?? this.votes,
      selectedOption: selectedOption ?? this.selectedOption,
      date: date,
    );
  }
}
