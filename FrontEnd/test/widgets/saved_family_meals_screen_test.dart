import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:doancn/screens/home/saved_family_meals_screen.dart';

void main() {
  Widget buildTestApp(Widget child) {
    return MaterialApp(home: child);
  }

  testWidgets(
      'SavedFamilyMealsScreen renders saved plans and exposes remove action',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        const SavedFamilyMealsScreen(
          autoLoadOnInit: false,
          initialSavedDayDetails: [
            {
              'day': 'Thứ 2',
              'data': {
                'ingredientCount': 4,
                'totalCost': 180000,
                'meals': [
                  {
                    'mealTypeVi': 'Bữa sáng',
                    'dish': {
                      'mealId': 'meal-1',
                      'name': 'Saved Chicken Meal',
                      'calories': 420,
                      'pricePerPerson': 45000,
                    },
                  },
                ],
              },
            },
          ],
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Saved Family Plans'), findsOneWidget);
    expect(find.text('Thứ 2'), findsOneWidget);
    expect(find.textContaining('4 ingredients'), findsOneWidget);
    await tester.tap(find.text('Thứ 2'));
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey('delete-saved-plan-Thứ 2')), findsOneWidget);
  });

  testWidgets('SavedFamilyMealsScreen shows empty state when no plans exist',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        const SavedFamilyMealsScreen(
          autoLoadOnInit: false,
          initialSavedDayDetails: [],
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(
        find.text('You have not saved any family plans yet'), findsOneWidget);
  });

  testWidgets('SavedFamilyMealsScreen opens meal detail sheet', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        SavedFamilyMealsScreen(
          autoLoadOnInit: false,
          initialSavedDayDetails: const [
            {
              'day': 'Thứ 2',
              'data': {
                'ingredientCount': 4,
                'totalCost': 180000,
                'meals': [
                  {
                    'mealTypeVi': 'Bữa sáng',
                    'dish': {
                      'mealId': 'meal-1',
                      'name': 'Saved Chicken Meal',
                      'calories': 420,
                      'pricePerPerson': 45000,
                    },
                  },
                ],
              },
            },
          ],
          mealDetailRequest: (_) async => http.Response(
            json.encode({
              'ingredients': [
                {'original': '100g chicken', 'price': 12000},
              ],
              'totalCostPerPerson': 12000,
            }),
            200,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.tap(find.text('Thứ 2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved Chicken Meal'));
    await tester.pumpAndSettle();

    expect(find.text('Ingredients:'), findsOneWidget);
    expect(find.text('100g chicken'), findsOneWidget);
    expect(find.textContaining('Total cost:'), findsOneWidget);
  });
}
