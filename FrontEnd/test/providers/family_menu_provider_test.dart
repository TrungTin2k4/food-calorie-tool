import 'package:flutter_test/flutter_test.dart';

import 'package:doancn/providers/family_menu_provider.dart';

void main() {
  group('FamilyMenuProvider', () {
    test('saveMinCost updates min cost state and notifies listeners', () {
      final provider = FamilyMenuProvider();
      var notifyCount = 0;

      provider.addListener(() {
        notifyCount++;
      });

      provider.saveMinCost(150000, 'Budget note');

      expect(provider.minCostPerPerson, 150000);
      expect(provider.minCostNote, 'Budget note');
      expect(notifyCount, 1);
    });

    test('saveMenu and resetMenu manage weekly menu state', () {
      final provider = FamilyMenuProvider();
      var notifyCount = 0;

      provider.addListener(() {
        notifyCount++;
      });

      provider.saveMenu(
        menu: {
          'Thứ 2': {
            'totalCost': 120000,
            'meals': ['Breakfast', 'Lunch', 'Dinner'],
          },
        },
        servings: 4,
        budget: 900000,
      );

      expect(provider.weeklyMenu['Thứ 2']?['totalCost'], 120000);
      expect(provider.lastServings, 4);
      expect(provider.lastBudget, 900000);

      provider.resetMenu();

      expect(provider.weeklyMenu, isEmpty);
      expect(provider.lastServings, isNull);
      expect(provider.lastBudget, isNull);
      expect(notifyCount, 2);
    });
  });
}
