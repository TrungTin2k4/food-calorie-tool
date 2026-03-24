import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:doancn/screens/home/meal_suggestion_screen.dart';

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
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget buildTestApp(Widget child) {
    return MaterialApp(home: child);
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'height': 172.0,
      'activity_level': 'frequent',
      'age': 28,
      'gender': 'male',
      'dislikedMeals': <String>[],
      'dislikedGroups': <String>[],
      'dislikedIngredients': <String>[],
      'dislikedBreakfastGroups': <String>[],
      'dislikedLunchGroups': <String>[],
      'dislikedDinnerGroups': <String>[],
    });
  });

  testWidgets(
      'MealSuggestionScreen shows error state when suggestion request fails',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        MealSuggestionScreen(
          weight: 68,
          suggestMealsRequest: (payload) async {
            if (payload.containsKey('overrideTargetCalories')) {
              return http.Response('server exploded', 500);
            }

            return http.Response(
              json.encode({'targetCaloriesPerDay': 1800}),
              200,
            );
          },
          mealHistoryRequest: () async => http.Response('[]', 200),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.textContaining('Lỗi server: 500'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets(
      'MealSuggestionScreen renders suggested meals and opens detail screen',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        MealSuggestionScreen(
          weight: 68,
          autoFetchOnInit: false,
          initialMeals: const [
            {
              'meal': 'Bữa sáng',
              'details': [
                {
                  '_id': 'meal-1',
                  'name': 'Test Oatmeal Bowl',
                  'calories': 420,
                  'protein': 18,
                  'fat': 10,
                  'carbs': 52,
                  'ingredients': ['50g oats', '200ml milk'],
                  'image_url': '',
                }
              ]
            }
          ],
          initialTargetCaloriesPerDay: 1800,
          initialGoal: 'maintain',
          initialBmi: 22.5,
          initialTargetWeeklyCalories: 12600,
          initialWeeklyCalorieBalance: 9500,
          detailScreenBuilder: (_) => const _StubScreen('Meal Detail Stub'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Trending Meals'), findsOneWidget);
    expect(find.text('Breakfast'), findsWidgets);
    expect(find.text('Test Oatmeal Bowl'), findsOneWidget);
    expect(find.textContaining('1800 kcal'), findsWidgets);

    await tester.ensureVisible(find.text('Test Oatmeal Bowl'));
    await tester.tap(find.text('Test Oatmeal Bowl'));
    await tester.pumpAndSettle();

    expect(find.text('Meal Detail Stub'), findsOneWidget);
  });
}
