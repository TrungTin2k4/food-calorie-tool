import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../services/auth_service.dart';
import '../services/session_service.dart';

class ApiClient {
  static Future<Map<String, String>> _buildHeaders({
    bool authenticated = false,
    Map<String, String>? headers,
  }) async {
    final resolvedHeaders = <String, String>{
      'Content-Type': 'application/json',
      ...?headers,
    };

    if (authenticated) {
      final token = await SessionService.getAuthToken();
      if (token != null && token.isNotEmpty) {
        resolvedHeaders['Authorization'] = 'Bearer $token';
      }
    }

    return resolvedHeaders;
  }

  static Future<http.Response> _executeRequest({
    required bool authenticated,
    required Future<http.Response> Function(Map<String, String> headers)
        request,
    Map<String, String>? headers,
    bool allowRefreshRetry = true,
  }) async {
    final requestHeaders = await _buildHeaders(
      authenticated: authenticated,
      headers: headers,
    );

    final response = await request(requestHeaders);

    if (authenticated &&
        allowRefreshRetry &&
        response.statusCode == 401 &&
        await SessionService.getRefreshToken() != null) {
      final refreshed = await AuthService.refreshSession();
      if (refreshed) {
        return _executeRequest(
          authenticated: authenticated,
          request: request,
          headers: headers,
          allowRefreshRetry: false,
        );
      }
    }

    return response;
  }

  static Future<http.Response> get(
    String path, {
    bool authenticated = false,
    Map<String, String>? headers,
  }) async {
    return _executeRequest(
      authenticated: authenticated,
      headers: headers,
      request: (requestHeaders) =>
          http.get(AppConfig.apiUri(path), headers: requestHeaders),
    );
  }

  static Future<http.Response> post(
    String path, {
    bool authenticated = false,
    Object? body,
    Map<String, String>? headers,
  }) async {
    return _executeRequest(
      authenticated: authenticated,
      headers: headers,
      request: (requestHeaders) => http.post(AppConfig.apiUri(path),
          headers: requestHeaders, body: body),
    );
  }

  static Future<http.Response> put(
    String path, {
    bool authenticated = false,
    Object? body,
    Map<String, String>? headers,
  }) async {
    return _executeRequest(
      authenticated: authenticated,
      headers: headers,
      request: (requestHeaders) =>
          http.put(AppConfig.apiUri(path), headers: requestHeaders, body: body),
    );
  }

  static Future<http.Response> delete(
    String path, {
    bool authenticated = false,
    Object? body,
    Map<String, String>? headers,
  }) async {
    return _executeRequest(
      authenticated: authenticated,
      headers: headers,
      request: (requestHeaders) => http.delete(
        AppConfig.apiUri(path),
        headers: requestHeaders,
        body: body,
      ),
    );
  }
}
