import '../models/announcement.dart';

class AnnouncementService {
  static Future<List<Announcement>> fetchAnnouncements() async {
    await Future.delayed(const Duration(seconds: 1));

    return [
      Announcement(
        title: 'Начало зимней сессии',
        description: 'С 15 декабря начинаются экзамены для студентов 1–3 курсов.',
        date: DateTime(2025, 12, 10),
      ),
      Announcement(
        title: 'Выдача учебников',
        description: 'Учебники по программированию выдаются в библиотеке до 20 декабря.',
        date: DateTime(2025, 12, 8),
      ),
      Announcement(
        title: 'Коворкинг для студентов',
        description: 'Каждую среду с 14:00 до 18:00 в аудитории 101 открыт коворкинг.',
        date: DateTime(2025, 12, 12),
      ),
      Announcement(
        title: 'Конкурс научных проектов',
        description: 'Приём заявок до 25 декабря. Победители получат призы.',
        date: DateTime(2025, 12, 9),
      ),
    ];
  }
}
