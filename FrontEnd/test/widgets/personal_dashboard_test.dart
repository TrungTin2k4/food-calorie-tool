import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:doancn/screens/home/personal_screen.dart';

void main() {
  Widget buildTestApp(Widget child) {
    return MaterialApp(home: child);
  }

  testWidgets('PersonalScreen renders dashboard insights from backend summary',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'name': 'Tester',
      'weight': 70.0,
      'height': 175.0,
    });

    await tester.pumpWidget(
      buildTestApp(
        PersonalScreen(
          dashboardOverride: () async => {
            'dashboard': {
              'summary': {
                'bmi': 22.5,
                'bmiCategory': 'normal',
                'plannedDaysCount': 4,
                'totalCaloriesThisWeek': 7200,
                'favoriteMealsCount': 2,
                'groceryItemsCount': 8,
                'mealPlanStreak': 3,
                'likedMealsCount': 5,
              },
              'favoriteMeals': [
                {'name': 'Chicken Bowl'},
                {'name': 'Berry Oatmeal'},
              ],
            },
          },
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('DASHBOARD INSIGHTS'), findsOneWidget);
    expect(find.text('22.5 • normal'), findsOneWidget);
    expect(find.text('7200'), findsOneWidget);
    expect(find.text('Chicken Bowl'), findsOneWidget);
    expect(find.text('Berry Oatmeal'), findsOneWidget);
  });
}
