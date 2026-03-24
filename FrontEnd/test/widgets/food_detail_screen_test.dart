import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:doancn/screens/workout/food_detail_screen.dart';

void main() {
  Widget buildTestApp(Widget child) {
    return MaterialApp(home: child);
  }

  testWidgets('FoodDetailScreen toggles favorite and feedback actions',
      (tester) async {
    bool favoriteState = false;
    String? feedbackState;

    await tester.pumpWidget(
      buildTestApp(
        FoodDetailScreen(
          meal: const {
            '_id': 'meal-1',
            'name': 'Chicken Bowl',
            'calories': 420,
            'protein': 30,
            'fat': 10,
            'carbs': 35,
            'ingredients': ['100g chicken'],
          },
          interactionOverride: () async => {
            'favoriteMealIds': const ['meal-1'],
            'feedbackByMealId': {
              'meal-1': {'sentiment': 'like'}
            },
          },
          toggleFavoriteOverride: (mealId, isFavorite) async {
            favoriteState = isFavorite ?? false;
            return {'isFavorite': favoriteState};
          },
          setFeedbackOverride: (mealId, sentiment) async {
            feedbackState = sentiment;
            return {
              'feedback': {'sentiment': feedbackState}
            };
          },
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Meal Feedback'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.favorite));
    await tester.pumpAndSettle();
    expect(favoriteState, isFalse);

    await tester.ensureVisible(find.text('Dislike'));
    await tester.tap(find.text('Dislike'), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 300));
    expect(feedbackState, 'dislike');
  });
}
