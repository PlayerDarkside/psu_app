import '../models/lesson.dart';

class ScheduleService {
  static Future<List<Lesson>> fetchSchedule() async {
    await Future.delayed(const Duration(seconds: 1));

    return [
      /// ======== ГРУППА 0424-01 ========
      // Понедельник, 15.12.2025
      Lesson(
        subject: 'Оперирование игровых проектов',
        teacher: 'Лазарева П.О.',
        time: '10:15-11:45',
        group: '0424-01',
        room: 'Л2-307',
        building: 'Площадь Ленина, 2',
        day: 'Пн',
        week: 16,
        date: DateTime(2025, 12, 15),
      ),
      Lesson(
        subject: 'Интернет-программирование',
        teacher: 'Лазарева П.О.',
        time: '12:30-14:00',
        group: '0424-01',
        room: 'Л2-309',
        building: 'Площадь Ленина, 2',
        day: 'Пн',
        week: 16,
        date: DateTime(2025, 12, 15),
      ),
      Lesson(
        subject: 'Мобильные приложения и дополненная реальность',
        teacher: 'Хмылко О.Н.',
        time: '14:15-15:45',
        group: '0424-01',
        room: 'Л2-308',
        building: 'Улица Леона Поземского, 6',
        day: 'Пн',
        week: 16,
        date: DateTime(2025, 12, 15),
      ),

      // Вторник, 16.12.2025
      Lesson(
        subject: 'Научно-исследовательская работа',
        teacher: '',
        time: '08:30-17:30',
        group: '0424-01',
        room: '',
        building: 'Площадь Ленина, 2',
        day: 'Вт',
        week: 16,
        date: DateTime(2025, 12, 16),
      ),

      // Среда, 17.12.2025
      Lesson(
        subject: 'Интернет-программирование',
        teacher: 'Лазарева П.О.',
        time: '08:30-11:45',
        group: '0424-01',
        room: 'Л2-309',
        building: 'Площадь Ленина, 2',
        day: 'Ср',
        week: 16,
        date: DateTime(2025, 12, 17),
      ),

      // Четверг, 18.12.2025
      Lesson(
        subject: 'Исследование операций',
        teacher: 'Мельник В.Н.',
        time: '10:15-11:45',
        group: '0424-01',
        room: '',
        building: 'Улица Советская, 21',
        day: 'Чт',
        week: 16,
        date: DateTime(2025, 12, 18),
      ),
      Lesson(
        subject: 'Мобильные приложения и дополненная реальность',
        teacher: 'Хмылко О.Н.',
        time: '12:30-14:00',
        group: '0424-01',
        room: 'Л2-308',
        building: 'Улица Леона Поземского, 6',
        day: 'Чт',
        week: 16,
        date: DateTime(2025, 12, 18),
      ),
      Lesson(
        subject: 'Компьютерная графика',
        teacher: 'Хмылко О.Н.',
        time: '14:15-17:30',
        group: '0424-01',
        room: '',
        building: 'Улица Некрасова, 24',
        day: 'Чт',
        week: 16,
        date: DateTime(2025, 12, 18),
      ),

      /// ======== ГРУППА 0292-02 ========
      // Понедельник, 15.12.2025
      Lesson(
        subject: 'Учебная практика: Воспитательная работа в школе',
        teacher: '',
        time: '08:30-14:00',
        group: '0292-02',
        room: '',
        building: 'Площадь Ленина, 2',
        day: 'Пн',
        week: 16,
        date: DateTime(2025, 12, 15),
      ),
      Lesson(
        subject: 'Физическая культура и спорт',
        teacher: 'Карпенко Е.В.',
        time: '14:15-15:45',
        group: '0292-02',
        room: '3-302',
        building: 'Улица Красноармейская, 1',
        day: 'Пн',
        week: 16,
        date: DateTime(2025, 12, 15),
      ),

      // Вторник, 16.12.2025
      Lesson(
        subject: 'Архитектура компьютера',
        teacher: 'Хмылко О.Н.',
        time: '14:15-15:45',
        group: '0292-02',
        room: 'Л2-308',
        building: 'Улица Леона Поземского, 6',
        day: 'Вт',
        week: 16,
        date: DateTime(2025, 12, 16),
      ),
      Lesson(
        subject: 'Программирование',
        teacher: 'Хмылко О.Н.',
        time: '16:00-17:30',
        group: '0292-02',
        room: 'Л2-308',
        building: 'Улица Леона Поземского, 6',
        day: 'Вт',
        week: 16,
        date: DateTime(2025, 12, 16),
      ),
      Lesson(
        subject: 'Иностранный язык, Немецкий',
        teacher: 'Белокурова Е.Ю.',
        time: '18:00-21:10',
        group: '0292-02',
        room: 'Л2-212',
        building: 'Площадь Ленина, 2',
        day: 'Вт',
        week: 16,
        date: DateTime(2025, 12, 16),
      ),

      // Среда, 17.12.2025
      Lesson(
        subject: 'Физическая культура и спорт',
        teacher: 'Карпенко Е.В.',
        time: '10:15-11:45',
        group: '0292-02',
        room: '3-15',
        building: 'Улица Красноармейская, 1',
        day: 'Ср',
        week: 16,
        date: DateTime(2025, 12, 17),
      ),
      Lesson(
        subject: 'Иностранный язык, Английский',
        teacher: 'Семенова Н.С.',
        time: '12:30-14:00',
        group: '0292-02',
        room: 'Л2-310',
        building: 'Улица Советская, 21',
        day: 'Ср',
        week: 16,
        date: DateTime(2025, 12, 17),
      ),
    ];
  }
}
