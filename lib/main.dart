import 'package:flutter/material.dart';

import 'models/user.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/notification_service.dart';
import 'services/push_token_service.dart';
import 'services/server_connection_monitor.dart';
import 'services/session_service.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';
import 'widgets/server_connection_banner.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await PushTokenService.initBackgroundHandler();
  await NotificationService.init(requestPermissions: false);
  await ThemeController.instance.load();
  final currentUser = await SessionService.loadUser();
  ServerConnectionMonitor.instance.start();

  runApp(MyApp(initialUser: currentUser));
}

class MyApp extends StatefulWidget {
  final User? initialUser;

  const MyApp({super.key, this.initialUser});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool _pushRegistrationStarted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _registerPushNotifications();
    });
  }

  Future<void> _registerPushNotifications() async {
    if (_pushRegistrationStarted) return;
    _pushRegistrationStarted = true;

    await NotificationService.requestPermissions();

    final user = widget.initialUser;
    if (user != null) {
      await PushTokenService.registerForUser(user);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.instance,
      builder: (context, themeMode, _) {
        return MaterialApp(
          title: 'ПсковГУ',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeMode,
          themeAnimationDuration: const Duration(milliseconds: 450),
          themeAnimationCurve: Curves.easeInOutCubic,
          builder: (context, child) {
            return ServerConnectionBanner(
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: _buildStartScreen(),
        );
      },
    );
  }

  Widget _buildStartScreen() {
    final user = widget.initialUser;

    if (user == null) {
      return const LoginScreen();
    }

    if (_isStaffRole(user.role)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        SessionService.clear();
      });
      return const LoginScreen(
        noticeText:
            'Кабинет преподавателя и администратора перенесён на локальный сайт: http://localhost:8080/staff/',
      );
    }

    return HomeScreen(user: user);
  }

  bool _isStaffRole(String role) {
    final normalizedRole = role.toUpperCase();
    return normalizedRole == 'ADMIN' ||
        normalizedRole == 'ADMINISTRATOR' ||
        normalizedRole == 'TEACHER';
  }
}
