import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:doancn/screens/home/ingredient_management_screen.dart';
import 'package:doancn/widgets/neu_components.dart';

void main() {
  Widget buildTestApp(Widget child) {
    return MaterialApp(home: child);
  }

  testWidgets('IngredientManagementScreen renders loaded ingredients',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        IngredientManagementScreen(
          loadIngredientsOverride: (search) async => [
            {
              '_id': 'ingredient-1',
              'name': 'chicken breast',
              'category': 'protein',
              'price': 120000,
              'unit': 'kg',
              'aliases': ['ức gà'],
            },
          ],
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Ingredient Management'), findsOneWidget);
    expect(find.text('chicken breast'), findsOneWidget);
    expect(find.textContaining('protein • 120000 d'), findsOneWidget);
    expect(find.text('Unit kg'), findsOneWidget);
    expect(find.text('ức gà'), findsOneWidget);
  });

  testWidgets(
      'IngredientManagementScreen creates an ingredient through editor form',
      (tester) async {
    final ingredients = <Map<String, dynamic>>[];
    Map<String, dynamic>? createdPayload;

    Future<List<Map<String, dynamic>>> loadIngredients(String search) async {
      if (search.isEmpty) {
        return List<Map<String, dynamic>>.from(ingredients);
      }

      return ingredients
          .where((ingredient) => ingredient['name']
              .toString()
              .toLowerCase()
              .contains(search.toLowerCase()))
          .toList();
    }

    await tester.pumpWidget(
      buildTestApp(
        IngredientManagementScreen(
          loadIngredientsOverride: loadIngredients,
          createIngredientOverride: (payload) async {
            createdPayload = payload;
            final ingredient = {
              '_id': 'ingredient-2',
              ...payload,
            };
            ingredients.add(ingredient);
            return ingredient;
          },
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Ingredient'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Ingredient name'),
      'fresh mint',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Category'),
      'herb',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Unit'),
      'kg',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Price'),
      '45000',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Aliases (comma separated)'),
      'mint, bạc hà',
    );

    final createButton =
        find.widgetWithText(PrimaryButton, 'Create Ingredient');
    await tester.ensureVisible(createButton);
    await tester.tap(createButton);
    await tester.pumpAndSettle();

    expect(createdPayload?['name'], 'fresh mint');
    expect(createdPayload?['category'], 'herb');
    expect(createdPayload?['unit'], 'kg');
    expect(createdPayload?['price'], 45000);
    expect(createdPayload?['aliases'], ['mint', 'bạc hà']);
    expect(find.text('fresh mint'), findsOneWidget);
  });
}
