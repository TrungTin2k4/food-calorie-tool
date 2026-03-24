import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:doancn/core/services/auth_service.dart';
import 'package:doancn/core/services/session_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AuthService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('storeAuthPayload persists auth and refresh tokens', () async {
      await AuthService.storeAuthPayload({
        'token': 'access-1',
        'refreshToken': 'refresh-1',
        'user': {
          'userId': 'user-1',
          'email': 'tester@example.com',
          'name': 'Tester',
        },
      });

      expect(await SessionService.getAuthToken(), 'access-1');
      expect(await SessionService.getRefreshToken(), 'refresh-1');
      expect(await SessionService.getUserId(), 'user-1');
    });

    test('refreshSession rotates stored tokens on success', () async {
      SharedPreferences.setMockInitialValues({
        'refreshToken': 'old-refresh',
        'authToken': 'old-access',
        'userId': 'user-1',
      });

      final refreshed = await AuthService.refreshSession(
        refreshRequestOverride: (refreshToken) async {
          expect(refreshToken, 'old-refresh');
          return http.Response(
            json.encode({
              'token': 'new-access',
              'refreshToken': 'new-refresh',
              'user': {
                'userId': 'user-1',
                'email': 'tester@example.com',
                'name': 'Tester',
              },
            }),
            200,
          );
        },
      );

      expect(refreshed, isTrue);
      expect(await SessionService.getAuthToken(), 'new-access');
      expect(await SessionService.getRefreshToken(), 'new-refresh');
    });

    test('refreshSession clears session on unauthorized refresh failure',
        () async {
      SharedPreferences.setMockInitialValues({
        'refreshToken': 'expired-refresh',
        'authToken': 'expired-access',
        'userId': 'user-1',
      });

      final refreshed = await AuthService.refreshSession(
        refreshRequestOverride: (_) async => http.Response(
          json.encode({'error': 'Refresh token expired'}),
          401,
        ),
      );

      expect(refreshed, isFalse);
      expect(await SessionService.getAuthToken(), isNull);
      expect(await SessionService.getRefreshToken(), isNull);
      expect(await SessionService.hasSession(), isFalse);
    });

    test('logout clears local session even when network request succeeds',
        () async {
      SharedPreferences.setMockInitialValues({
        'authToken': 'access-token',
        'refreshToken': 'refresh-token',
        'userId': 'user-1',
        'goal': 'maintain',
      });

      String? logoutToken;
      await AuthService.logout(
        logoutRequestOverride: (refreshToken) async {
          logoutToken = refreshToken;
          return http.Response('{}', 200);
        },
      );

      expect(logoutToken, 'refresh-token');
      expect(await SessionService.getAuthToken(), isNull);
      expect(await SessionService.getRefreshToken(), isNull);
      expect(await SessionService.getUserId(), isNull);
    });
  });
}
