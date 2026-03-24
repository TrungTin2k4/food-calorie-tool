import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:doancn/core/services/notification_service.dart';

class _FakeNotificationSchedulerAdapter
    implements NotificationSchedulerAdapter {
  final List<Map<String, dynamic>> scheduled = [];
  int cancelAllCalls = 0;
  bool initialized = false;
  bool permissionsRequested = false;

  @override
  Future<void> cancelAll() async {
    cancelAllCalls += 1;
    scheduled.clear();
  }

  @override
  Future<void> initialize() async {
    initialized = true;
  }

  @override
  Future<void> requestPermissions() async {
    permissionsRequested = true;
  }

  @override
  Future<void> scheduleDaily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    scheduled.add({
      'id': id,
      'title': title,
      'body': body,
      'hour': hour,
      'minute': minute,
    });
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NotificationService', () {
    late _FakeNotificationSchedulerAdapter adapter;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      adapter = _FakeNotificationSchedulerAdapter();
      NotificationService.useTestAdapter(adapter);
    });

    tearDown(() {
      NotificationService.resetForTests();
    });

    test('schedules meal, workout, and hydration reminders from settings',
        () async {
      await NotificationService.scheduleFromSettings({
        'breakfastEnabled': true,
        'breakfastTime': '07:30',
        'lunchEnabled': true,
        'lunchTime': '12:15',
        'dinnerEnabled': false,
        'dinnerTime': '19:00',
        'workoutEnabled': true,
        'workoutTime': '18:45',
        'waterEnabled': true,
        'waterIntervalMinutes': 120,
        'waterStartHour': 10,
        'waterEndHour': 14,
      });

      expect(adapter.cancelAllCalls, 1);
      expect(
          adapter.scheduled
              .any((item) => item['title'] == 'Breakfast Reminder'),
          isTrue);
      expect(adapter.scheduled.any((item) => item['title'] == 'Lunch Reminder'),
          isTrue);
      expect(
          adapter.scheduled.any((item) => item['title'] == 'Workout Reminder'),
          isTrue);
      expect(
          adapter.scheduled.any((item) => item['title'] == 'Dinner Reminder'),
          isFalse);
      expect(
          adapter.scheduled
              .where((item) => item['title'] == 'Hydration Reminder')
              .length,
          3);
    });

    test('reads reminder settings from preferences and schedules them',
        () async {
      SharedPreferences.setMockInitialValues({
        'reminder_breakfast_enabled': true,
        'reminder_breakfast_time': '06:45',
        'reminder_lunch_enabled': false,
        'reminder_dinner_enabled': true,
        'reminder_dinner_time': '19:30',
        'reminder_workout_enabled': false,
        'reminder_water_enabled': false,
      });

      await NotificationService.scheduleFromPreferences();

      expect(
          adapter.scheduled
              .any((item) => item['title'] == 'Breakfast Reminder'),
          isTrue);
      expect(
          adapter.scheduled.any((item) => item['title'] == 'Dinner Reminder'),
          isTrue);
      expect(adapter.scheduled.any((item) => item['title'] == 'Lunch Reminder'),
          isFalse);
    });
  });
}
