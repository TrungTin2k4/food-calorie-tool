import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:doancn/screens/home/meal_management_screen.dart';
import 'package:doancn/widgets/neu_components.dart';

void main() {
  Widget buildTestApp(Widget child) {
    return MaterialApp(home: child);
  }

  testWidgets('MealManagementScreen renders loaded meals', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        MealManagementScreen(
          loadMealsOverride: (search) async => [
            {
              '_id': 'meal-1',
              'name': 'Chicken Bowl',
              'group': 'gà',
              'calories': 420,
              'protein': 30,
              'fat': 10,
              'carbs': 35,
              'ingredients': ['100g chicken', '100g rice'],
            },
          ],
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Meal Management'), findsOneWidget);
    expect(find.text('Chicken Bowl'), findsOneWidget);
    expect(find.textContaining('gà • 420 kcal'), findsOneWidget);
    expect(find.text('2 ingredients'), findsOneWidget);
  });

  testWidgets('MealManagementScreen creates a meal through editor form',
      (tester) async {
    final meals = <Map<String, dynamic>>[];
    Map<String, dynamic>? createdPayload;

    Future<List<Map<String, dynamic>>> loadMeals(String search) async {
      if (search.isEmpty) {
        return List<Map<String, dynamic>>.from(meals);
      }

      return meals
          .where((meal) => meal['name']
              .toString()
              .toLowerCase()
              .contains(search.toLowerCase()))
          .toList();
    }

    await tester.pumpWidget(
      buildTestApp(
        MealManagementScreen(
          loadMealsOverride: loadMeals,
          loadIngredientsOverride: () async => [
            {
              '_id': 'ingredient-1',
              'name': 'oats',
              'unit': 'g',
            },
          ],
          createMealOverride: (payload) async {
            createdPayload = payload;
            final meal = {
              '_id': 'meal-2',
              'ingredientItems': payload['ingredientItems'],
              'ingredients': ['50 g oats'],
              ...payload,
            };
            meals.add(meal);
            return meal;
          },
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Meal'));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Meal name'), 'Protein Oats');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Group'), 'yến mạch');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Calories'), '350');
    await tester.enterText(find.widgetWithText(TextFormField, 'Protein'), '24');
    await tester.enterText(find.widgetWithText(TextFormField, 'Fat'), '8');
    await tester.enterText(find.widgetWithText(TextFormField, 'Carbs'), '42');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Instructions'), 'Mix and serve');
    await tester.enterText(find.widgetWithText(TextFormField, 'Qty'), '50');

    final createButton = find.widgetWithText(PrimaryButton, 'Create Meal');
    await tester.ensureVisible(createButton);
    await tester.tap(createButton);
    await tester.pumpAndSettle();

    expect(createdPayload?['name'], 'Protein Oats');
    expect(createdPayload?['group'], 'yến mạch');
    expect(createdPayload?['ingredientItems'], [
      {
        'ingredientId': 'ingredient-1',
        'name': 'oats',
        'quantity': 50,
        'unit': 'g',
      }
    ]);
    expect(find.text('Protein Oats'), findsOneWidget);
  });
}
