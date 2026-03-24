import 'package:shared_preferences/shared_preferences.dart';

class SessionService {
  static const String _authTokenKey = 'authToken';
  static const String _refreshTokenKey = 'refreshToken';
  static const String _userIdKey = 'userId';
  static const String _userEmailKey = 'userEmail';
  static const String _userNameKey = 'userName';
  static const String _userRoleKey = 'userRole';
  static const List<String> _profileKeys = [
    'name',
    'disease',
    'weight',
    'height',
    'age',
    'gender',
    'activity_level',
    'goal',
    'free_time',
    'family_size',
    'weekly_budget',
    'reminder_breakfast_enabled',
    'reminder_breakfast_time',
    'reminder_lunch_enabled',
    'reminder_lunch_time',
    'reminder_dinner_enabled',
    'reminder_dinner_time',
    'reminder_workout_enabled',
    'reminder_workout_time',
    'reminder_water_enabled',
    'reminder_water_interval_minutes',
    'reminder_water_start_hour',
    'reminder_water_end_hour',
    'survey_completed',
    'start_date',
    'dislikedMeals',
    'dislikedGroups',
    'dislikedIngredients',
    'dislikedBreakfastGroups',
    'dislikedLunchGroups',
    'dislikedDinnerGroups',
    'meal_history_latest',
  ];

  static Future<void> saveSession({
    required String token,
    String? refreshToken,
    required Map<String, dynamic> user,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    final userId = user['userId']?.toString();
    final email = user['email']?.toString();
    final name = user['name']?.toString();
    final role = user['role']?.toString();

    final previousUserId = prefs.getString(_userIdKey);
    if (previousUserId != null && userId != null && previousUserId != userId) {
      await _clearUserScopedData(prefs);
    }

    await prefs.setString(_authTokenKey, token);

    if (refreshToken != null && refreshToken.isNotEmpty) {
      await prefs.setString(_refreshTokenKey, refreshToken);
    }

    if (userId != null && userId.isNotEmpty) {
      await prefs.setString(_userIdKey, userId);
    }

    if (email != null && email.isNotEmpty) {
      await prefs.setString(_userEmailKey, email);
    }

    if (name != null) {
      await prefs.setString(_userNameKey, name);
    }

    if (role != null && role.isNotEmpty) {
      await prefs.setString(_userRoleKey, role);
    }
  }

  static Future<String?> getAuthToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_authTokenKey);
  }

  static Future<String?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userIdKey);
  }

  static Future<String?> getRefreshToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_refreshTokenKey);
  }

  static Future<String?> getUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userRoleKey);
  }

  static Future<bool> isAdmin() async {
    return (await getUserRole()) == 'admin';
  }

  static Future<void> updateTokens({
    required String authToken,
    String? refreshToken,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_authTokenKey, authToken);

    if (refreshToken != null && refreshToken.isNotEmpty) {
      await prefs.setString(_refreshTokenKey, refreshToken);
    }
  }

  static Future<bool> hasSession() async {
    final token = await getAuthToken();
    final refreshToken = await getRefreshToken();
    return (token != null && token.isNotEmpty) ||
        (refreshToken != null && refreshToken.isNotEmpty);
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_authTokenKey);
    await prefs.remove(_refreshTokenKey);
    await prefs.remove(_userIdKey);
    await prefs.remove(_userEmailKey);
    await prefs.remove(_userNameKey);
    await prefs.remove(_userRoleKey);
    await _clearUserScopedData(prefs);
  }

  static Future<void> _clearUserScopedData(SharedPreferences prefs) async {
    for (final key in _profileKeys) {
      await prefs.remove(key);
    }

    for (final key in List<String>.from(prefs.getKeys())) {
      if (key.startsWith('meal_history_')) {
        await prefs.remove(key);
      }
    }
  }
}
