import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:doancn/screens/home/ingredient_price_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget buildTestApp(Widget child) {
    return MaterialApp(home: child);
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
      'IngredientPriceScreen shows empty state when grocery list is empty',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        const IngredientPriceScreen(
          autoLoadOnInit: false,
          initialWeeklyData: {
            'days': [],
            'ingredients': [],
            'totalPrice': 0,
            'totalItems': 0,
          },
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('No grocery items found'), findsOneWidget);
  });

  testWidgets(
      'IngredientPriceScreen renders weekly grocery list and toggles item',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'userId': 'user-1',
    });

    await tester.pumpWidget(
      buildTestApp(
        const IngredientPriceScreen(
          autoLoadOnInit: false,
          initialWeeklyData: {
            'days': [
              {
                'day': 'monday',
                'dayLabel': 'Thứ 2',
                'totalPrice': 24000,
              },
              {
                'day': 'wednesday',
                'dayLabel': 'Thứ 4',
                'totalPrice': 24000,
              },
            ],
            'ingredients': [
              {
                'ingredientId': 'ingredient-1',
                'name': '200g chicken',
                'ingredientItem': {
                  'name': 'chicken',
                  'displayText': '200g chicken',
                  'quantity': 200,
                  'unit': 'g',
                },
                'quantity': 200,
                'unit': 'g',
                'price': 24000,
                'category': 'protein',
                'dayLabels': ['Thứ 2', 'Thứ 4'],
              },
            ],
            'totalPrice': 24000,
            'totalItems': 1,
          },
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Shopping List'), findsOneWidget);
    expect(find.text('200g chicken'), findsOneWidget);
    expect(find.text('Thứ 2'), findsWidgets);
    expect(find.textContaining('24.000đ'), findsWidgets);

    await tester.tap(find.text('200g chicken'));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getStringList('grocery_checked_items_user-1'),
      ['id:ingredient-1:g'],
    );
  });
}
