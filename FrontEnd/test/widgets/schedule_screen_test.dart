import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:doancn/screens/home/schedule_screen.dart';
import 'package:doancn/widgets/neu_components.dart';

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

  testWidgets(
      'ScheduleScreen shows empty planner state and opens suggestion flow',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        ScheduleScreen(
          autoLoadOnInit: false,
          initialSelectedDayIndex: 0,
          mealSuggestionBuilder: () => const _StubScreen('Suggestion Stub'),
          mealHistoryBuilder: (_) => const _StubScreen('Daily Log Stub'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('No meals scheduled for this day'), findsOneWidget);

    final suggestionButton =
        find.widgetWithText(PrimaryButton, 'Meal Suggestion');
    await tester.ensureVisible(suggestionButton);
    await tester.tap(suggestionButton);
    await tester.pumpAndSettle();

    expect(find.text('Suggestion Stub'), findsOneWidget);
  });

  testWidgets('ScheduleScreen renders selected day plan and opens meal detail',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        ScheduleScreen(
          autoLoadOnInit: false,
          initialSelectedDayIndex: 0,
          initialWeeklyPlan: const {
            'Thứ 2': {
              'day': 'monday',
              'selectedCalories': 620.0,
              'mealCount': 2,
              'sections': {
                'Breakfast': [
                  {
                    '_id': 'meal-1',
                    'name': 'Berry Oatmeal',
                    'calories': 320,
                    'protein': 10,
                    'fat': 8,
                    'carbs': 45,
                    'ingredients': ['50g oats'],
                    'ingredientItems': [
                      {'displayText': '50g oats'}
                    ],
                  },
                ],
                'Lunch': [
                  {
                    '_id': 'meal-2',
                    'name': 'Chicken Salad',
                    'calories': 300,
                    'protein': 25,
                    'fat': 9,
                    'carbs': 14,
                    'ingredients': ['100g chicken'],
                    'ingredientItems': [
                      {'displayText': '100g chicken'}
                    ],
                  },
                ],
                'Dinner': <Map<String, Object>>[],
              },
            },
          },
          detailScreenBuilder: (_) => const _StubScreen('Meal Detail Stub'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Weekly Meal Plan'), findsOneWidget);
    expect(find.text('Breakfast'), findsOneWidget);
    expect(find.text('Berry Oatmeal'), findsOneWidget);
    expect(find.textContaining('620 kcal total'), findsOneWidget);

    await tester.ensureVisible(find.text('Berry Oatmeal'));
    await tester.tap(find.text('Berry Oatmeal'));
    await tester.pumpAndSettle();

    expect(find.text('Meal Detail Stub'), findsOneWidget);
  });
}
