import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../network/api_client.dart';
import 'session_service.dart';

class ProfileService {
  static Future<Map<String, dynamic>?> syncProfileToLocal() async {
    try {
      final response = await ApiClient.get('/profile/me', authenticated: true);

      if (response.statusCode == 200) {
        final data = Map<String, dynamic>.from(json.decode(response.body));
        await _cacheProfileResponse(data);
        return data;
      }

      if (response.statusCode == 401 || response.statusCode == 403) {
        await SessionService.clearSession();
      }
    } catch (_) {
      // Keep local cached profile as fallback when offline.
    }

    return null;
  }

  static Future<Map<String, dynamic>?> syncPreferencesToLocal() async {
    try {
      final response =
          await ApiClient.get('/preferences/me', authenticated: true);

      if (response.statusCode == 200) {
        final data = Map<String, dynamic>.from(json.decode(response.body));
        await _cacheProfileResponse(data);
        return data;
      }

      if (response.statusCode == 401 || response.statusCode == 403) {
        await SessionService.clearSession();
      }
    } catch (_) {
      // Keep local cached preferences as fallback when offline.
    }

    return null;
  }

  static Future<bool> updateProfile(Map<String, dynamic> payload) async {
    try {
      final response = await ApiClient.put(
        '/profile/me',
        authenticated: true,
        body: json.encode(payload),
      );

      if (response.statusCode == 200) {
        final data = Map<String, dynamic>.from(json.decode(response.body));
        await _cacheProfileResponse(data);
        return true;
      }

      if (response.statusCode == 401 || response.statusCode == 403) {
        await SessionService.clearSession();
      }
    } catch (_) {
      // Ignore here and let caller show a friendly message.
    }

    return false;
  }

  static Future<bool> updatePreferences(Map<String, dynamic> payload) async {
    try {
      final response = await ApiClient.put(
        '/preferences/me',
        authenticated: true,
        body: json.encode(payload),
      );

      if (response.statusCode == 200) {
        final data = Map<String, dynamic>.from(json.decode(response.body));
        await _cacheProfileResponse(data);
        return true;
      }

      if (response.statusCode == 401 || response.statusCode == 403) {
        await SessionService.clearSession();
      }
    } catch (_) {
      // Ignore here and let caller show a friendly message.
    }

    return false;
  }

  static Future<void> _cacheProfileResponse(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    final user = Map<String, dynamic>.from(data['user'] ?? {});
    final profile = Map<String, dynamic>.from(
      data['profile'] ?? data['preferences'] ?? {},
    );
    final dislikes = Map<String, dynamic>.from(profile['dislikes'] ?? {});

    await _setOrRemoveString(
      prefs,
      'name',
      (user['name'] ?? profile['name'])?.toString(),
    );
    await _setOrRemoveString(prefs, 'disease', profile['disease']?.toString());
    await _setOrRemoveInt(prefs, 'age', _asInt(profile['age']));
    await _setOrRemoveDouble(prefs, 'weight', _asDouble(profile['weight']));
    await _setOrRemoveDouble(prefs, 'height', _asDouble(profile['height']));
    await _setOrRemoveString(prefs, 'gender', profile['gender']?.toString());
    await _setOrRemoveString(prefs, 'goal', profile['goal']?.toString());
    await _setOrRemoveString(
      prefs,
      'activity_level',
      profile['activityLevel']?.toString(),
    );
    await _setOrRemoveString(
      prefs,
      'free_time',
      profile['freeTime']?.toString(),
    );
    await _setOrRemoveInt(prefs, 'family_size', _asInt(profile['familySize']));
    await _setOrRemoveDouble(
      prefs,
      'weekly_budget',
      _asDouble(profile['weeklyBudget']),
    );

    final reminders = Map<String, dynamic>.from(profile['reminders'] ?? {});
    await prefs.setBool(
      'reminder_breakfast_enabled',
      reminders['breakfastEnabled'] != false,
    );
    await _setOrRemoveString(
      prefs,
      'reminder_breakfast_time',
      reminders['breakfastTime']?.toString(),
    );
    await prefs.setBool(
      'reminder_lunch_enabled',
      reminders['lunchEnabled'] != false,
    );
    await _setOrRemoveString(
      prefs,
      'reminder_lunch_time',
      reminders['lunchTime']?.toString(),
    );
    await prefs.setBool(
      'reminder_dinner_enabled',
      reminders['dinnerEnabled'] != false,
    );
    await _setOrRemoveString(
      prefs,
      'reminder_dinner_time',
      reminders['dinnerTime']?.toString(),
    );
    await prefs.setBool(
      'reminder_workout_enabled',
      reminders['workoutEnabled'] == true,
    );
    await _setOrRemoveString(
      prefs,
      'reminder_workout_time',
      reminders['workoutTime']?.toString(),
    );
    await prefs.setBool(
      'reminder_water_enabled',
      reminders['waterEnabled'] == true,
    );
    await _setOrRemoveInt(
      prefs,
      'reminder_water_interval_minutes',
      _asInt(reminders['waterIntervalMinutes']),
    );
    await _setOrRemoveInt(
      prefs,
      'reminder_water_start_hour',
      _asInt(reminders['waterStartHour']),
    );
    await _setOrRemoveInt(
      prefs,
      'reminder_water_end_hour',
      _asInt(reminders['waterEndHour']),
    );

    await prefs.setBool('survey_completed', profile['surveyCompleted'] == true);

    if (profile['startDate'] != null &&
        profile['startDate'].toString().isNotEmpty) {
      await prefs.setString('start_date', profile['startDate'].toString());
    } else {
      await prefs.remove('start_date');
    }

    await _setStringList(
      prefs,
      'dislikedMeals',
      _toStringList(dislikes['dislikedMeals']),
    );
    await _setStringList(
      prefs,
      'dislikedGroups',
      _toStringList(dislikes['dislikedGroups']),
    );
    await _setStringList(
      prefs,
      'dislikedIngredients',
      _toStringList(dislikes['dislikedIngredients']),
    );
    await _setStringList(
      prefs,
      'dislikedBreakfastGroups',
      _toStringList(dislikes['dislikedBreakfastGroups']),
    );
    await _setStringList(
      prefs,
      'dislikedLunchGroups',
      _toStringList(dislikes['dislikedLunchGroups']),
    );
    await _setStringList(
      prefs,
      'dislikedDinnerGroups',
      _toStringList(dislikes['dislikedDinnerGroups']),
    );
  }

  static int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return null;
  }

  static double? _asDouble(dynamic value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return null;
  }

  static List<String> _toStringList(dynamic value) {
    if (value is! List) return const [];

    return value
        .whereType<String>()
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  static Future<void> _setOrRemoveString(
    SharedPreferences prefs,
    String key,
    String? value,
  ) async {
    if (value == null || value.trim().isEmpty) {
      await prefs.remove(key);
      return;
    }

    await prefs.setString(key, value.trim());
  }

  static Future<void> _setOrRemoveInt(
    SharedPreferences prefs,
    String key,
    int? value,
  ) async {
    if (value == null) {
      await prefs.remove(key);
      return;
    }

    await prefs.setInt(key, value);
  }

  static Future<void> _setOrRemoveDouble(
    SharedPreferences prefs,
    String key,
    double? value,
  ) async {
    if (value == null) {
      await prefs.remove(key);
      return;
    }

    await prefs.setDouble(key, value);
  }

  static Future<void> _setStringList(
    SharedPreferences prefs,
    String key,
    List<String> values,
  ) async {
    await prefs.setStringList(key, values);
  }
}
