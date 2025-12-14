import 'package:flutter/material.dart';
import 'package:psu_app/screens/forum_screen.dart';
import 'package:psu_app/screens/interest_groups_screen.dart';
import 'package:psu_app/screens/notifications_screen.dart';
import 'package:psu_app/screens/profile_screen.dart';
import 'package:psu_app/screens/schedule_screen.dart';
import 'package:psu_app/screens/gradebook_screen.dart';
import 'announcement_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ПсковГУ'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          children: [
            _HomeCard(
              icon: Icons.schedule,
              title: 'Расписание',
              onTap: () {
                Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ScheduleScreen(),
                  ),
          );
      },
),
            _HomeCard(
              icon: Icons.grade,
              title: 'Зачётная книжка',
              onTap: () {
                Navigator.push(
                  context,
                MaterialPageRoute(builder: (_) => const GradebookScreen(studentName: 'Иванов Иван Иванович')),
              );},
            ),
            _HomeCard(
              icon: Icons.campaign,
              title: 'Объявления',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AnnouncementScreen()),
                );
              },
            ),
            _HomeCard(
              icon: Icons.person,
              title: 'Профиль',
              onTap: () {
                Navigator.push(
                  context, 
                  MaterialPageRoute(builder: (_) => const ProfileScreen())
                );
              },
            ),
            _HomeCard(
              icon: Icons.person,
              title: 'Форум',
              onTap: () {
                Navigator.push(
                  context, 
                  MaterialPageRoute(builder: (_) => ForumScreen())
                );
              },
            ),
            _HomeCard(
              icon: Icons.person,
              title: 'Группы по интересам',
              onTap: () {
                Navigator.push(
                  context, 
                  MaterialPageRoute(builder: (_) => InterestGroupsScreen())
                );
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Главная',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.notifications),
            label: 'Уведомления',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Настройки',
          ),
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
}

class _HomeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _HomeCard({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 48,
              color: Theme.of(context).primaryColor,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
