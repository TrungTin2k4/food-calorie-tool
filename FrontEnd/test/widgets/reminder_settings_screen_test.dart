import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:doancn/screens/home/reminder_settings_screen.dart';
import 'package:doancn/widgets/neu_components.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget buildTestApp(Widget child) {
    return MaterialApp(home: child);
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('ReminderSettingsScreen loads stored preferences',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'reminder_breakfast_enabled': true,
      'reminder_breakfast_time': '07:30',
      'reminder_water_enabled': true,
      'reminder_water_interval_minutes': 90,
    });

    await tester.pumpWidget(
      buildTestApp(const ReminderSettingsScreen()),
    );

    await tester.pumpAndSettle();

    expect(find.text('Scheduled at 07:30'), findsOneWidget);
    expect(find.textContaining('Every 90 mins'), findsOneWidget);
  });

  testWidgets('ReminderSettingsScreen saves reminder payload and schedules it',
      (tester) async {
    Map<String, dynamic>? updatedPayload;
    Map<String, dynamic>? scheduledPayload;

    await tester.pumpWidget(
      buildTestApp(
        ReminderSettingsScreen(
          updatePreferencesOverride: (payload) async {
            updatedPayload = payload;
            return true;
          },
          scheduleRemindersOverride: (reminders) async {
            scheduledPayload = reminders;
          },
        ),
      ),
    );

    await tester.pumpAndSettle();

    final saveButton =
        find.widgetWithText(PrimaryButton, 'Save Reminder Settings');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(updatedPayload?['reminders'], isA<Map<String, dynamic>>());
    expect(
        (updatedPayload?['reminders'] as Map<String, dynamic>)['breakfastTime'],
        '07:00');
    expect(scheduledPayload?['breakfastTime'], '07:00');
    expect(find.text('Reminder settings saved successfully.'), findsOneWidget);
  });
}
