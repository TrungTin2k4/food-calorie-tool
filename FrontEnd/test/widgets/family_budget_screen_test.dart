import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:doancn/screens/home/family_budget_screen.dart';

class _StubScreen extends StatelessWidget {
  const _StubScreen(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: Text(label)),
    );
  }
}

void main() {
  Widget buildTestApp(Widget child) {
    return MaterialApp(home: child);
  }

  testWidgets('FamilyBudgetScreen validates invalid servings input',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        const FamilyBudgetScreen(autoLoadSavedDays: false),
      ),
    );

    await tester.enterText(find.byType(TextField).at(0), '0');
    await tester.enterText(find.byType(TextField).at(1), '1000000');
    await tester.ensureVisible(find.text('Generate Menu'));
    await tester.tap(find.text('Generate Menu'));
    await tester.pumpAndSettle();

    expect(find.text('Invalid number of servings.'), findsOneWidget);
  });

  testWidgets('FamilyBudgetScreen displays weekly menu from prepared data',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        const FamilyBudgetScreen(
          autoLoadSavedDays: false,
          initialWeeklyMenu: {
            'Thứ 2': {
              'ingredientCount': 4,
              'totalCost': 180000,
              'meals': [
                {
                  'mealTypeVi': 'Bữa sáng',
                  'dish': {
                    'mealId': 'meal-1',
                    'name': 'Test Chicken Meal',
                    'calories': 420,
                    'pricePerPerson': 45000,
                  }
                }
              ],
            },
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('7-Day Menu'), findsOneWidget);
    expect(find.text('Monday'), findsOneWidget);

    await tester.ensureVisible(find.text('Monday'));
    await tester.tap(find.text('Monday'));
    await tester.pumpAndSettle();

    expect(find.text('Breakfast'), findsOneWidget);
    expect(find.text('Test Chicken Meal'), findsOneWidget);
  });

  testWidgets('FamilyBudgetScreen opens meal detail bottom sheet',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        FamilyBudgetScreen(
          autoLoadSavedDays: false,
          initialWeeklyMenu: const {
            'Thứ 2': {
              'ingredientCount': 4,
              'totalCost': 180000,
              'meals': [
                {
                  'mealTypeVi': 'Bữa sáng',
                  'dish': {
                    'mealId': 'meal-1',
                    'name': 'Test Chicken Meal',
                    'calories': 420,
                    'pricePerPerson': 45000,
                  }
                }
              ],
            },
          },
          mealDetailRequest: (mealId) async => http.Response(
            json.encode({
              'ingredients': [
                {'original': '100g chicken', 'price': 12000},
                {'original': '50g rice', 'price': 3000},
              ],
              'totalCostPerPerson': 15000,
            }),
            200,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Monday'));
    await tester.tap(find.text('Monday'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Test Chicken Meal'));
    await tester.tap(find.text('Test Chicken Meal'));
    await tester.pumpAndSettle();

    expect(find.text('Ingredients:'), findsOneWidget);
    expect(find.text('100g chicken'), findsOneWidget);
    expect(find.textContaining('Total cost:'), findsOneWidget);
  });

  testWidgets('FamilyBudgetScreen opens grocery list screen from View All',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        FamilyBudgetScreen(
          autoLoadSavedDays: false,
          groceryListBuilder: () => const _StubScreen('Grocery Stub'),
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.tap(find.text('View All'));
    await tester.pumpAndSettle();

    expect(find.text('Grocery Stub'), findsOneWidget);
  });

  testWidgets('FamilyBudgetScreen opens saved family plans screen',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        FamilyBudgetScreen(
          autoLoadSavedDays: false,
          savedFamilyMealsBuilder: () => const _StubScreen('Saved Plans Stub'),
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Saved Plans Stub'), findsOneWidget);
  });
}
