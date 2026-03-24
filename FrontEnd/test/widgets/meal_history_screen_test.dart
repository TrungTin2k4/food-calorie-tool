import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:doancn/screens/home/meal_history_screen.dart';

void main() {
  Widget buildTestApp(Widget child) {
    return MaterialApp(home: child);
  }

  testWidgets('MealHistoryScreen shows empty state when no history exists',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        const MealHistoryScreen(
          autoLoadOnInit: false,
          initialSelectedDayIndex: 0,
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('No meal history for this day'), findsOneWidget);
  });

  testWidgets('MealHistoryScreen renders and clears selected day history',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        MealHistoryScreen(
          autoLoadOnInit: false,
          initialSelectedDayIndex: 0,
          initialWeeklyMeals: const {
            'Thứ 2': [
              {
                'selectedCalories': 420,
                'targetCalories': 2000,
                'meals': [
                  {
                    'meal': 'Bữa sáng',
                    'details': [
                      {
                        'name': 'Test Chicken Bowl',
                        'protein': 24,
                        'carbs': 32,
                        'fat': 10,
                        'calories': 420,
                      },
                    ],
                  },
                ],
              },
            ],
          },
          deleteDayHistoryRequest: (day) async => http.Response('{}', 200),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Calories Consumed'), findsOneWidget);
    expect(find.text('Breakfast'), findsOneWidget);
    expect(find.text('Test Chicken Bowl'), findsOneWidget);

    await tester.ensureVisible(find.text('Clear Day'));
    await tester.tap(find.text('Clear Day'));
    await tester.pumpAndSettle();

    expect(find.text('No meal history for this day'), findsOneWidget);
  });
}
