import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:doancn/screens/auth/login_screen.dart';
import 'package:doancn/screens/home/family_budget_screen.dart';
import 'package:doancn/screens/home/meal_suggestion_screen.dart';
import 'package:doancn/screens/setup/personal_info_screen.dart';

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
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Widget buildTestApp(Widget child) {
    return MaterialApp(home: child);
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('user logs in, completes setup, and reaches home',
      (tester) async {
    Map<String, dynamic>? capturedProfilePayload;

    SharedPreferences.setMockInitialValues({
      'gender': 'male',
      'goal': 'maintain',
      'activity_level': 'frequent',
      'free_time': '30_to_60',
      'survey_completed': false,
    });

    await tester.pumpWidget(
      buildTestApp(
        LoginScreen(
          showBackgroundImage: false,
          loginRequest: (_, __) async => http.Response(
            json.encode({
              'token': 'token-123',
              'user': {
                'userId': 'user-1',
                'email': 'tester@example.com',
                'name': 'Tester',
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
          syncProfileOverride: () async {},
          personalInfoBuilder: (_) => PersonalInfoScreen(
            syncProfileOverride: () async {},
            updateProfileOverride: (payload) async {
              capturedProfilePayload = payload;
              return true;
            },
            homeBuilder: (_) => const _StubScreen('Integration Home'),
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField).at(0), 'tester@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'password123');
    await tester.ensureVisible(find.text('Sign In'));
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Tell us about yourself'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), '25');
    await tester.enterText(find.byType(TextField).at(1), '70');
    await tester.enterText(find.byType(TextField).at(2), '175');
    await tester.ensureVisible(find.text('Complete Setup'));
    await tester.tap(find.text('Complete Setup'));
    await tester.pumpAndSettle();

    expect(find.text('Integration Home'), findsOneWidget);
    expect(capturedProfilePayload?['age'], 25);
    expect(capturedProfilePayload?['gender'], 'male');
    expect(capturedProfilePayload?['goal'], 'maintain');
    expect(capturedProfilePayload?['activityLevel'], 'frequent');
    expect(capturedProfilePayload?['freeTime'], '30_to_60');
    expect(capturedProfilePayload?['surveyCompleted'], true);
  });

  testWidgets('user saves a suggested meal plan to meal history',
      (tester) async {
    Map<String, dynamic>? savedMealHistoryPayload;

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

    Future<http.Response> suggestionResponse(
        Map<String, dynamic> payload) async {
      if (!payload.containsKey('overrideTargetCalories')) {
        return http.Response(
          json.encode({'targetCaloriesPerDay': 1800}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      return http.Response(
        json.encode({
          'targetCaloriesPerDay': 1800,
          'goal': 'maintain',
          'bmi': '22.50',
          'meals': [
            {
              'meal': 'Bữa sáng',
              'details': [
                {
                  '_id': 'meal-1',
                  'name': 'Integration Oatmeal Bowl',
                  'calories': 420,
                  'protein': 18,
                  'fat': 10,
                  'carbs': 52,
                  'ingredients': ['50g oats', '200ml milk'],
                  'image_url': '',
                },
              ],
            },
          ],
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }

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
                  'name': 'Integration Oatmeal Bowl',
                  'calories': 420,
                  'protein': 18,
                  'fat': 10,
                  'carbs': 52,
                  'ingredients': ['50g oats', '200ml milk'],
                  'image_url': '',
                },
              ],
            },
          ],
          initialTargetCaloriesPerDay: 1800,
          initialGoal: 'maintain',
          initialBmi: 22.5,
          initialTargetWeeklyCalories: 12600,
          initialWeeklyCalorieBalance: 9200,
          suggestMealsRequest: suggestionResponse,
          mealHistoryRequest: () async => http.Response(
            '[]',
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
          saveMealHistoryRequest: (payload) async {
            savedMealHistoryPayload = payload;
            return http.Response(
              json.encode({'message': 'ok'}),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          },
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Integration Oatmeal Bowl'), findsOneWidget);

    await tester.tap(find.byTooltip('Add meal to history'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thứ 2'));
    await tester.pumpAndSettle();

    expect(find.text('Đã thêm thực đơn vào Thứ 2'), findsOneWidget);
    expect(savedMealHistoryPayload?['day'], 'monday');
    expect((savedMealHistoryPayload?['meals'] as List?)?.length, 1);
  });

  testWidgets('user generates a family budget menu and opens meal detail',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        FamilyBudgetScreen(
          autoLoadSavedDays: false,
          generateMenuRequest: (payload) async => http.Response(
            json.encode({
              'days': [
                {
                  'dayKeyVi': 'Thứ 2',
                  'ingredientCount': 4,
                  'totalCost': 180000,
                  'meals': [
                    {
                      'mealTypeVi': 'Bữa sáng',
                      'dish': {
                        'mealId': 'meal-1',
                        'name': 'Integration Chicken Meal',
                        'calories': 420,
                        'pricePerPerson': 45000,
                      },
                    },
                  ],
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
          mealDetailRequest: (_) async => http.Response(
            json.encode({
              'ingredients': [
                {'original': '100g chicken', 'price': 12000},
                {'original': '50g rice', 'price': 3000},
              ],
              'totalCostPerPerson': 15000,
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField).at(0), '3');
    await tester.enterText(find.byType(TextField).at(1), '1000000');
    await tester.ensureVisible(find.text('Generate Menu'));
    await tester.tap(find.text('Generate Menu'));
    await tester.pumpAndSettle();

    expect(find.text('7-Day Menu'), findsOneWidget);
    await tester.ensureVisible(find.text('Monday'));
    await tester.tap(find.text('Monday'));
    await tester.pumpAndSettle();

    expect(find.text('Integration Chicken Meal'), findsOneWidget);
    await tester.ensureVisible(find.text('Integration Chicken Meal'));
    await tester.tap(find.text('Integration Chicken Meal'));
    await tester.pumpAndSettle();

    expect(find.text('Ingredients:'), findsOneWidget);
    expect(find.text('100g chicken'), findsOneWidget);
    expect(find.textContaining('Total cost:'), findsOneWidget);
  });
}
