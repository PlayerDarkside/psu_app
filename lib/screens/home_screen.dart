import 'package:flutter/material.dart';
import 'package:psu_app/screens/group_screen.dart';
import 'package:psu_app/screens/teachersScreen.dart';
import '../models/student.dart';
import 'profile_screen.dart';
import 'gradebook_screen.dart';
import 'forum_screen.dart';
import 'interest_groups_screen.dart';
import 'announcement_screen.dart';
import 'notifications_screen.dart';

class HomeScreen extends StatelessWidget {
  final Student student;

  const HomeScreen({super.key, required this.student});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Добро пожаловать, ${student.name}')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          children: [
            _HomeCard(
              icon: Icons.schedule,
              title: 'Расписание',
              onTap: () => _showScheduleOptions(context),
            ),
            _HomeCard(
              icon: Icons.grade,
              title: 'Зачётная книжка',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => GradebookScreen(
                    studentId: student.id,
                    studentName: student.name,
                  ),
                ),
              ),
            ),
            _HomeCard(
              icon: Icons.campaign,
              title: 'Объявления',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AnnouncementScreen()),
              ),
            ),
            _HomeCard(
              icon: Icons.person,
              title: 'Профиль',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ProfileScreen(student: student)),
              ),
            ),
            _HomeCard(
              icon: Icons.forum,
              title: 'Форум',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ForumScreen()),
              ),
            ),
            _HomeCard(
              icon: Icons.groups,
              title: 'Группы по интересам',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const InterestGroupsScreen()),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Главная'),
          BottomNavigationBarItem(icon: Icon(Icons.notifications), label: 'Уведомления'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Настройки'),
        ],
        currentIndex: 0,
        onTap: (index) {
          if (index == 1) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            );
          }
        },
      ),
    );
  }

  void _showScheduleOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.group),
            title: const Text('Расписание групп'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const GroupsScreen()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.person),
            title: const Text('Расписание преподавателей'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TeachersScreen()),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _HomeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _HomeCard({required this.icon, required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 48, color: Theme.of(context).primaryColor),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
