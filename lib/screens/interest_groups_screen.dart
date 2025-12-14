import 'package:flutter/material.dart';

// Модель группы
class InterestGroup {
  final String name;
  final String description;
  final int members;
  final String socialLink; // название соцсети

  const InterestGroup({
    required this.name,
    required this.description,
    required this.members,
    required this.socialLink,
  });
}

class InterestGroupsScreen extends StatelessWidget {
  const InterestGroupsScreen({super.key});

  final List<InterestGroup> groups = const [
    InterestGroup(
      name: 'Flutter Dev',
      description: 'Обсуждаем Flutter, Dart, делимся кодом и проектами.',
      members: 42,
      socialLink: 'Telegram',
    ),
    InterestGroup(
      name: 'Фотография',
      description: 'Учимся делать красивые фото, делимся снимками и лайфхаками.',
      members: 28,
      socialLink: 'VK',
    ),
    InterestGroup(
      name: 'Спортивные активности',
      description: 'Организация совместных тренировок и мероприятий.',
      members: 36,
      socialLink: 'Instagram',
    ),
    InterestGroup(
      name: 'Музыкальные таланты',
      description: 'Играем на инструментах, делимся музыкой, обсуждаем концерты.',
      members: 21,
      socialLink: 'Telegram',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Группы по интересам')),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: groups.length,
        itemBuilder: (context, index) {
          final group = groups[index];
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 3,
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      // Плейсхолдер аватарки группы
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: Colors.blue.shade200,
                        child: Text(
                          group.name[0],
                          style: const TextStyle(fontSize: 24, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 16),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(group.name,
                                style: const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text('Участников: ${group.members}',
                                style: const TextStyle(color: Colors.grey)),
                            const SizedBox(height: 4),
                            Text(group.description,
                                maxLines: 2, overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
  width: double.infinity,
  child: ElevatedButton.icon(
    onPressed: () {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Переход по ссылке на ${group.socialLink} группы "${group.name}"...'),
        ),
      );
    },
    icon: const Icon(Icons.link),
    label: Text('Ссылка на ${group.socialLink}'),
    style: ElevatedButton.styleFrom(
      backgroundColor: Colors.lightBlue.shade200, // мягкий голубой
      padding: const EdgeInsets.symmetric(vertical: 14),
    ),
  ),
),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
