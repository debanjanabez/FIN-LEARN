import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/core/progress_preferences.dart';

void main() {
  testWidgets('Restored demo opens dashboard and profile with saved progress', (tester) async {
    ProgressPreferences.selectUser(null);
    SharedPreferences.setMockInitialValues({
      'finora_onboarding_seen': true,
      'finora_demo_signed_in': true,
      'finora_demo_name': 'Debanjana',
      'finora_xp': 95,
      'finora_quizzes': 1,
      'video_lessons.completed': ['lesson_1'],
    });
    await tester.pumpWidget(const FinoraApp());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Hey, Debanjana!'), findsOneWidget);
    expect(find.text('95'), findsOneWidget);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Your profile'), findsOneWidget);
    expect(find.text('Debanjana'), findsOneWidget);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Quizzes'));
    await tester.pumpAndSettle();
    expect(find.text('Ready to level up your money skills?'), findsOneWidget);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Stocks'));
    await tester.pumpAndSettle();
    expect(find.text('Paper Trading'), findsOneWidget);
    expect(find.text('₹10,00,000.00'), findsNWidgets(2));
    await tester.tap(find.widgetWithText(NavigationDestination, 'Home'));
    await tester.pumpAndSettle();
    expect(find.text('Hey, Debanjana!'), findsOneWidget);
    expect(find.text('95'), findsOneWidget);
  });
}
