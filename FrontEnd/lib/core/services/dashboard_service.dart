import 'dart:convert';

import '../network/api_client.dart';

class DashboardService {
  static Future<Map<String, dynamic>?> fetchDashboard() async {
    try {
      final response =
          await ApiClient.get('/dashboard/me', authenticated: true);

      if (response.statusCode == 200) {
        return Map<String, dynamic>.from(json.decode(response.body));
      }
    } catch (_) {
      // Ignore here and let UI fall back gracefully.
    }

    return null;
  }
}
