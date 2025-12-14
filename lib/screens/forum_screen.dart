import 'package:flutter/material.dart';
import 'thread_screen.dart';

class ForumPost {
  final String title;
  final String author;
  final List<String> messages;

  ForumPost({
    required this.title,
    required this.author,
    required this.messages,
  });
}

class ForumScreen extends StatelessWidget {
  ForumScreen({super.key});

  final List<ForumPost> posts = [
  ForumPost(
    title: 'Подготовка к экзамену по математике',
    author: 'Иван Иванов',
    messages: [
      'Привет! Кто готовится к экзамену по математике?',
      'Я готовлюсь, могу поделиться конспектами.',
    ],
  ),
  ForumPost(
    title: 'Материалы по физике',
    author: 'Мария Петрова',
    messages: [
      'Есть материалы по физике, могу поделиться.',
    ],
  ),
];


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Форум студентов')),
      body: ListView.builder(
        itemCount: posts.length,
        itemBuilder: (context, index) {
          final post = posts[index];
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 2,
            child: ListTile(
              title: Text(post.title, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('Автор: ${post.author}'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ThreadScreen(post: post),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
