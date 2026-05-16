import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:psu_app/main.dart';
import 'package:psu_app/models/user.dart';

void main() {
  testWidgets('shows login screen without a saved session', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.byIcon(Icons.school_rounded), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
  });

  testWidgets('opens student home with an initial session', (tester) async {
    const user = User(
      id: 1,
      name: 'Student User',
      email: 'student@example.com',
      role: 'STUDENT',
    );

    await tester.pumpWidget(const MyApp(initialUser: user));

    expect(find.text('Student User'), findsOneWidget);
    expect(find.byType(GridView), findsOneWidget);
  });
}
