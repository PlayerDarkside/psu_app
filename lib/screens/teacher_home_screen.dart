import 'package:flutter/material.dart';

class TeacherHomeScreen extends StatelessWidget {
  final int teacherId;
  final String? name;

  const TeacherHomeScreen({required this.teacherId, this.name, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Преподаватель: ${name ?? teacherId}'),
      ),
      body: Center(
        child: Text('Добро пожаловать, преподаватель!'),
      ),
    );
  }
}
