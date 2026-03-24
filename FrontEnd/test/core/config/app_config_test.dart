import 'package:flutter_test/flutter_test.dart';

import 'package:doancn/core/config/app_config.dart';

void main() {
  group('AppConfig', () {
    test('builds api uri with leading slash', () {
      final uri = AppConfig.apiUri('/login');

      expect(uri.toString(), 'http://10.0.2.2:3000/login');
    });

    test('builds api uri without leading slash', () {
      final uri = AppConfig.apiUri('register');

      expect(uri.toString(), 'http://10.0.2.2:3000/register');
    });

    test('builds asset url correctly', () {
      final assetUrl = AppConfig.apiAssetUrl('/images/meal.jpg');

      expect(assetUrl, 'http://10.0.2.2:3000/images/meal.jpg');
    });
  });
}
