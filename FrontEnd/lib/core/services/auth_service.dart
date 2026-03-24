import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import 'notification_service.dart';
import 'session_service.dart';

class AuthService {
  static Future<bool>? _refreshFuture;

  static Future<void> storeAuthPayload(Map<String, dynamic> payload) async {
    final token = payload['token']?.toString();
    final refreshToken = payload['refreshToken']?.toString();
    final user = Map<String, dynamic>.from(payload['user'] ?? {});

    if (token == null || token.isEmpty) {
      throw Exception('Missing auth token in response');
    }

    await SessionService.saveSession(
      token: token,
      refreshToken: refreshToken,
      user: user,
    );
  }

  static Future<bool> refreshSession({
    Future<http.Response> Function(String refreshToken)? refreshRequestOverride,
  }) async {
    if (_refreshFuture != null) {
      return _refreshFuture!;
    }

    _refreshFuture =
        _runRefreshSession(refreshRequestOverride: refreshRequestOverride);

    try {
      return await _refreshFuture!;
    } finally {
      _refreshFuture = null;
    }
  }

  static Future<bool> _runRefreshSession({
    Future<http.Response> Function(String refreshToken)? refreshRequestOverride,
  }) async {
    final refreshToken = await SessionService.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      return false;
    }

    try {
      final response = await (refreshRequestOverride?.call(refreshToken) ??
          http.post(
            AppConfig.apiUri('/auth/refresh'),
            headers: const {'Content-Type': 'application/json'},
            body: json.encode({'refreshToken': refreshToken}),
          ));

      if (response.statusCode == 200) {
        final data = Map<String, dynamic>.from(json.decode(response.body));
        await storeAuthPayload(data);
        return true;
      }

      if (response.statusCode == 401 || response.statusCode == 403) {
        await SessionService.clearSession();
      }
    } catch (_) {
      return false;
    }

    return false;
  }

  static Future<void> logout({
    Future<http.Response> Function(String refreshToken)? logoutRequestOverride,
  }) async {
    final refreshToken = await SessionService.getRefreshToken();

    try {
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await (logoutRequestOverride?.call(refreshToken) ??
            http.post(
              AppConfig.apiUri('/auth/logout'),
              headers: const {'Content-Type': 'application/json'},
              body: json.encode({'refreshToken': refreshToken}),
            ));
      }
    } catch (_) {
      // Ignore logout network errors and still clear the local session.
    } finally {
      await NotificationService.clearAllReminders();
      await SessionService.clearSession();
    }
  }
}
