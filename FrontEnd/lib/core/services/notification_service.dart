import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

abstract class NotificationSchedulerAdapter {
  Future<void> initialize();
  Future<void> requestPermissions();
  Future<void> cancelAll();
  Future<void> scheduleDaily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  });
}

class FlutterNotificationSchedulerAdapter
    implements NotificationSchedulerAdapter {
  FlutterNotificationSchedulerAdapter()
      : _plugin = FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  @override
  Future<void> initialize() async {
    tz.initializeTimeZones();

    try {
      final timezoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timezoneName));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('UTC'));
    }

    const androidInitializationSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    await _plugin.initialize(
      const InitializationSettings(
        android: androidInitializationSettings,
      ),
    );
  }

  @override
  Future<void> requestPermissions() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
  }

  @override
  Future<void> cancelAll() => _plugin.cancelAll();

  @override
  Future<void> scheduleDaily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    const androidDetails = AndroidNotificationDetails(
      'wellness_reminders',
      'Wellness Reminders',
      channelDescription: 'Meal, workout, and hydration reminders',
      importance: Importance.max,
      priority: Priority.high,
    );

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduledDate,
      const NotificationDetails(android: androidDetails),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }
}

class NotificationService {
  static NotificationSchedulerAdapter _adapter =
      FlutterNotificationSchedulerAdapter();
  static bool _initialized = false;

  static Future<void> initialize(
      {NotificationSchedulerAdapter? adapter}) async {
    if (kIsWeb) {
      return;
    }

    if (adapter != null) {
      _adapter = adapter;
    }

    if (_initialized) {
      return;
    }

    await _adapter.initialize();
    await _adapter.requestPermissions();
    _initialized = true;
  }

  static void useTestAdapter(NotificationSchedulerAdapter adapter) {
    _adapter = adapter;
    _initialized = true;
  }

  static void resetForTests() {
    _adapter = FlutterNotificationSchedulerAdapter();
    _initialized = false;
  }

  static Map<String, dynamic> readReminderSettings(SharedPreferences prefs) {
    return {
      'breakfastEnabled': prefs.getBool('reminder_breakfast_enabled') ?? true,
      'breakfastTime': prefs.getString('reminder_breakfast_time') ?? '07:00',
      'lunchEnabled': prefs.getBool('reminder_lunch_enabled') ?? true,
      'lunchTime': prefs.getString('reminder_lunch_time') ?? '12:00',
      'dinnerEnabled': prefs.getBool('reminder_dinner_enabled') ?? true,
      'dinnerTime': prefs.getString('reminder_dinner_time') ?? '19:00',
      'workoutEnabled': prefs.getBool('reminder_workout_enabled') ?? false,
      'workoutTime': prefs.getString('reminder_workout_time') ?? '18:00',
      'waterEnabled': prefs.getBool('reminder_water_enabled') ?? false,
      'waterIntervalMinutes':
          prefs.getInt('reminder_water_interval_minutes') ?? 120,
      'waterStartHour': prefs.getInt('reminder_water_start_hour') ?? 9,
      'waterEndHour': prefs.getInt('reminder_water_end_hour') ?? 21,
    };
  }

  static Future<void> scheduleFromPreferences({
    Future<SharedPreferences> Function()? preferencesOverride,
  }) async {
    if (!_initialized) {
      return;
    }

    final prefs =
        await (preferencesOverride?.call() ?? SharedPreferences.getInstance());
    await scheduleFromSettings(readReminderSettings(prefs));
  }

  static Future<void> scheduleFromSettings(
      Map<String, dynamic> reminders) async {
    if (!_initialized) {
      return;
    }

    await _adapter.cancelAll();

    await _scheduleMealReminder(
      id: 100,
      enabled: reminders['breakfastEnabled'] == true,
      time: reminders['breakfastTime']?.toString(),
      title: 'Breakfast Reminder',
      body: 'Time to start your day with a planned breakfast.',
    );

    await _scheduleMealReminder(
      id: 101,
      enabled: reminders['lunchEnabled'] == true,
      time: reminders['lunchTime']?.toString(),
      title: 'Lunch Reminder',
      body: 'Take a break and enjoy your planned lunch.',
    );

    await _scheduleMealReminder(
      id: 102,
      enabled: reminders['dinnerEnabled'] == true,
      time: reminders['dinnerTime']?.toString(),
      title: 'Dinner Reminder',
      body: 'Your dinner reminder is here.',
    );

    await _scheduleMealReminder(
      id: 103,
      enabled: reminders['workoutEnabled'] == true,
      time: reminders['workoutTime']?.toString(),
      title: 'Workout Reminder',
      body: 'Time for your workout session.',
    );

    if (reminders['waterEnabled'] == true) {
      final interval =
          (reminders['waterIntervalMinutes'] as num?)?.toInt() ?? 120;
      final startHour = (reminders['waterStartHour'] as num?)?.toInt() ?? 9;
      final endHour = (reminders['waterEndHour'] as num?)?.toInt() ?? 21;

      var id = 200;
      for (int minuteOfDay = startHour * 60;
          minuteOfDay <= endHour * 60;
          minuteOfDay += interval) {
        final hour = minuteOfDay ~/ 60;
        final minute = minuteOfDay % 60;

        if (hour > 23) break;

        await _adapter.scheduleDaily(
          id: id,
          title: 'Hydration Reminder',
          body: 'Take a moment to drink some water.',
          hour: hour,
          minute: minute,
        );
        id += 1;
      }
    }
  }

  static Future<void> clearAllReminders() async {
    if (!_initialized) {
      return;
    }

    await _adapter.cancelAll();
  }

  static Future<void> _scheduleMealReminder({
    required int id,
    required bool enabled,
    required String? time,
    required String title,
    required String body,
  }) async {
    if (!enabled ||
        time == null ||
        !RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$').hasMatch(time)) {
      return;
    }

    final parts = time.split(':');
    await _adapter.scheduleDaily(
      id: id,
      title: title,
      body: body,
      hour: int.parse(parts[0]),
      minute: int.parse(parts[1]),
    );
  }
}
