import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:doancn/core/services/session_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SessionService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('saveSession stores token and user identity', () async {
      await SessionService.saveSession(
        token: 'token-123',
        refreshToken: 'refresh-123',
        user: {
          'userId': 'user-1',
          'email': 'tester@example.com',
          'name': 'Tester',
          'role': 'admin',
        },
      );

      final prefs = await SharedPreferences.getInstance();

      expect(await SessionService.getAuthToken(), 'token-123');
      expect(await SessionService.getRefreshToken(), 'refresh-123');
      expect(await SessionService.getUserId(), 'user-1');
      expect(await SessionService.getUserRole(), 'admin');
      expect(await SessionService.isAdmin(), isTrue);
      expect(await SessionService.hasSession(), isTrue);
      expect(prefs.getString('userEmail'), 'tester@example.com');
      expect(prefs.getString('userName'), 'Tester');
    });

    test('clearSession removes token and cached user-scoped data', () async {
      SharedPreferences.setMockInitialValues({
        'authToken': 'old-token',
        'refreshToken': 'refresh-token',
        'userId': 'user-1',
        'userEmail': 'tester@example.com',
        'userName': 'Tester',
        'survey_completed': true,
        'meal_history_monday': 'cached-history',
        'meal_history_latest': 'latest',
      });

      await SessionService.clearSession();

      final prefs = await SharedPreferences.getInstance();

      expect(await SessionService.getAuthToken(), isNull);
      expect(await SessionService.getRefreshToken(), isNull);
      expect(await SessionService.getUserId(), isNull);
      expect(await SessionService.getUserRole(), isNull);
      expect(await SessionService.hasSession(), isFalse);
      expect(prefs.getString('userEmail'), isNull);
      expect(prefs.getString('userName'), isNull);
      expect(prefs.getBool('survey_completed'), isNull);
      expect(prefs.getString('meal_history_monday'), isNull);
      expect(prefs.getString('meal_history_latest'), isNull);
    });

    test('saveSession clears old cached profile data when user changes',
        () async {
      SharedPreferences.setMockInitialValues({
        'userId': 'old-user',
        'goal': 'lose-weight',
        'meal_history_tuesday': 'cached-history',
        'meal_history_latest': 'latest',
      });

      await SessionService.saveSession(
        token: 'new-token',
        refreshToken: 'new-refresh-token',
        user: {
          'userId': 'new-user',
          'email': 'new@example.com',
          'name': 'New User',
          'role': 'user',
        },
      );

      final prefs = await SharedPreferences.getInstance();

      expect(await SessionService.getAuthToken(), 'new-token');
      expect(await SessionService.getRefreshToken(), 'new-refresh-token');
      expect(await SessionService.getUserId(), 'new-user');
      expect(await SessionService.getUserRole(), 'user');
      expect(await SessionService.isAdmin(), isFalse);
      expect(prefs.getString('goal'), isNull);
      expect(prefs.getString('meal_history_tuesday'), isNull);
      expect(prefs.getString('meal_history_latest'), isNull);
    });

    test('hasSession remains true when only refresh token exists', () async {
      SharedPreferences.setMockInitialValues({
        'refreshToken': 'refresh-only-token',
      });

      expect(await SessionService.getAuthToken(), isNull);
      expect(await SessionService.getRefreshToken(), 'refresh-only-token');
      expect(await SessionService.hasSession(), isTrue);
    });
  });
}
