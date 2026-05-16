class ForumTopics {
  static const all = 'Все';
  static const fallback = 'Прочее';

  static const categories = [
    'Проблемы с учёбой',
    'Математика',
    'Программирование',
    'Flutter',
    'Java',
    fallback,
  ];

  static const filters = [all, ...categories];

  static String normalize(String? topic) {
    final value = topic?.trim();

    if (value == null || value.isEmpty) {
      return fallback;
    }

    return categories.contains(value) ? value : fallback;
  }

  static List<String> normalizeMany(Object? topics, {String? fallbackTopic}) {
    final values = <String>[];

    if (topics is List) {
      values.addAll(topics.map((topic) => topic.toString()));
    } else if (topics is String) {
      values.addAll(topics.split(','));
    }

    if (values.isEmpty && fallbackTopic != null) {
      values.addAll(fallbackTopic.split(','));
    }

    final normalized = values.map(normalize).toSet().toList();
    return normalized.isEmpty ? [fallback] : normalized;
  }
}
