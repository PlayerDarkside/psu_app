import '../models/poll.dart';

class PollService {
  static Future<List<Poll>> fetchPolls() async {
    await Future.delayed(const Duration(seconds: 1));

    return [
      Poll(
        question: 'Хотите ли вы больше онлайн-лекций?',
        options: ['Да', 'Нет', 'Не уверен'],
        date: DateTime(2025, 12, 11),
      ),
      Poll(
        question: 'Как часто вы посещаете библиотеку?',
        options: ['Каждый день', 'Раз в неделю', 'Редко', 'Никогда'],
        date: DateTime(2025, 12, 9),
      ),
    ];
  }
}
