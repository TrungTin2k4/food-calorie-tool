import 'dart:convert';

import '../network/api_client.dart';

class MealInteractionService {
  static Future<Map<String, dynamic>> fetchInteractions() async {
    final response =
        await ApiClient.get('/meals/interactions/me', authenticated: true);

    if (response.statusCode != 200) {
      throw Exception('Không thể tải trạng thái món ăn');
    }

    return Map<String, dynamic>.from(json.decode(response.body));
  }

  static Future<Map<String, dynamic>> toggleFavorite(
    String mealId, {
    bool? isFavorite,
  }) async {
    final response = await ApiClient.post(
      '/meals/$mealId/favorite',
      authenticated: true,
      body: json.encode({
        if (isFavorite != null) 'isFavorite': isFavorite,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Không thể cập nhật favorite');
    }

    return Map<String, dynamic>.from(json.decode(response.body));
  }

  static Future<Map<String, dynamic>> setFeedback(
    String mealId, {
    String? sentiment,
    String? note,
  }) async {
    final response = await ApiClient.put(
      '/meals/$mealId/feedback',
      authenticated: true,
      body: json.encode({
        'sentiment': sentiment ?? '',
        if (note != null) 'note': note,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Không thể lưu feedback');
    }

    return Map<String, dynamic>.from(json.decode(response.body));
  }
}
