import 'package:flutter/foundation.dart';

class FamilyMenuProvider with ChangeNotifier {
  /// Chi phí tối thiểu / người / tuần
  num? minCostPerPerson;
  String? minCostNote;

  /// Menu 7 ngày
  /// key = "Thứ 2"..."Chủ nhật"
  Map<String, Map<String, dynamic>> weeklyMenu = {};

  /// Lần nhập gần nhất
  int? lastServings;
  num? lastBudget;

  void saveMinCost(num? cost, String? note) {
    minCostPerPerson = cost;
    minCostNote = note;
    notifyListeners();
  }

  void saveMenu({
    required Map<String, Map<String, dynamic>> menu,
    required int servings,
    required num budget,
  }) {
    weeklyMenu = menu;
    lastServings = servings;
    lastBudget = budget;
    notifyListeners();
  }

  void resetMenu() {
    weeklyMenu.clear();
    lastServings = null;
    lastBudget = null;
    notifyListeners();
  }
}
