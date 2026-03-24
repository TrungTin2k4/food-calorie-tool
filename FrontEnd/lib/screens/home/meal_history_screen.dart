// lib/screens/home/meal_history_screen.dart
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../core/network/api_client.dart';
import '../../theme/app_colors.dart';
import '../../widgets/neu_components.dart';

class MealHistoryScreen extends StatefulWidget {
  const MealHistoryScreen({
    super.key,
    this.autoLoadOnInit = true,
    this.initialWeeklyMeals,
    this.initialAvailableDishes,
    this.initialSelectedDayIndex,
    this.fetchAvailableDishesRequest,
    this.fetchWeeklyHistoryRequest,
    this.deleteDayHistoryRequest,
    this.saveMealHistoryRequest,
  });

  final bool autoLoadOnInit;
  final Map<String, List<dynamic>>? initialWeeklyMeals;
  final List<Map<String, dynamic>>? initialAvailableDishes;
  final int? initialSelectedDayIndex;
  final Future<http.Response> Function()? fetchAvailableDishesRequest;
  final Future<http.Response> Function()? fetchWeeklyHistoryRequest;
  final Future<http.Response> Function(String englishDay)?
      deleteDayHistoryRequest;
  final Future<http.Response> Function(Map<String, dynamic> payload)?
      saveMealHistoryRequest;

  @override
  State<MealHistoryScreen> createState() => _MealHistoryScreenState();
}

class _MealHistoryScreenState extends State<MealHistoryScreen> {
  Map<String, List<dynamic>> weeklyMeals = {};
  List<Map<String, dynamic>> _allAvailableDishes = [];
  bool _isLoadingDishes = true;
  bool _isLoadingHistory = true;

  final List<String> weekdaysVi = [
    "Thứ 2",
    "Thứ 3",
    "Thứ 4",
    "Thứ 5",
    "Thứ 6",
    "Thứ 7",
    "Chủ nhật"
  ];
  final List<String> weekdaysEn = [
    "Mon",
    "Tue",
    "Wed",
    "Thu",
    "Fri",
    "Sat",
    "Sun"
  ];
  late int _selectedDayIndex;

  @override
  void initState() {
    super.initState();
    _selectedDayIndex =
        widget.initialSelectedDayIndex ?? DateTime.now().weekday - 1;
    weeklyMeals = widget.initialWeeklyMeals != null
        ? Map<String, List<dynamic>>.from(widget.initialWeeklyMeals!)
        : {};
    _allAvailableDishes = widget.initialAvailableDishes != null
        ? List<Map<String, dynamic>>.from(widget.initialAvailableDishes!)
        : [];
    _isLoadingHistory =
        widget.autoLoadOnInit && widget.initialWeeklyMeals == null;
    _isLoadingDishes =
        widget.autoLoadOnInit && widget.initialAvailableDishes == null;

    if (widget.autoLoadOnInit) {
      if (widget.initialAvailableDishes == null) {
        _fetchAvailableDishes();
      }
      if (widget.initialWeeklyMeals == null) {
        loadWeeklyHistory();
      }
    }
  }

  String _toEnglishDay(String dayVi) {
    const mapping = {
      'Thứ 2': 'monday',
      'Thứ 3': 'tuesday',
      'Thứ 4': 'wednesday',
      'Thứ 5': 'thursday',
      'Thứ 6': 'friday',
      'Thứ 7': 'saturday',
      'Chủ nhật': 'sunday',
    };

    return mapping[dayVi] ?? 'monday';
  }

  String _toVietnameseDay(String? dayEn) {
    const mapping = {
      'monday': 'Thứ 2',
      'tuesday': 'Thứ 3',
      'wednesday': 'Thứ 4',
      'thursday': 'Thứ 5',
      'friday': 'Thứ 6',
      'saturday': 'Thứ 7',
      'sunday': 'Chủ nhật',
    };

    return mapping[(dayEn ?? '').toLowerCase()] ?? (dayEn ?? 'Thứ 2');
  }

  String _toMealTypeLabel(String? mealType) {
    switch ((mealType ?? '').toLowerCase()) {
      case 'breakfast':
        return 'Bữa sáng';
      case 'dinner':
        return 'Bữa tối';
      case 'lunch':
      default:
        return 'Bữa trưa';
    }
  }

  String _toMealTypeValue(String? mealLabel) {
    switch ((mealLabel ?? '').toLowerCase()) {
      case 'bữa sáng':
        return 'breakfast';
      case 'bữa tối':
        return 'dinner';
      case 'bữa chiều':
      case 'bữa trưa':
      default:
        return 'lunch';
    }
  }

  Map<String, dynamic> _buildEntryFromServerHistory(
      Map<String, dynamic> history) {
    final groupedMeals = <String, List<Map<String, dynamic>>>{
      'Bữa sáng': [],
      'Bữa trưa': [],
      'Bữa tối': [],
    };

    double selectedCalories = 0;
    final rawMeals = history['meals'];

    if (rawMeals is List) {
      for (final item in rawMeals) {
        if (item is! Map) continue;

        final mealTypeLabel = _toMealTypeLabel(item['mealType']?.toString());
        final mealId = item['mealId'];
        final dish = <String, dynamic>{
          '_id': mealId is Map ? mealId['_id'] : mealId,
          'name': item['mealName'] ?? 'Unnamed Dish',
          'ingredients': item['ingredients'] ?? [],
          'calories': item['calories'] ?? 0,
          'protein': item['protein'] ?? 0,
          'fat': item['fat'] ?? 0,
          'carbs': item['carbs'] ?? 0,
          'image_url': item['image_url'],
        };

        groupedMeals.putIfAbsent(mealTypeLabel, () => []).add(dish);
        selectedCalories += (item['calories'] as num?)?.toDouble() ?? 0;
      }
    }

    final meals = groupedMeals.entries
        .where((entry) => entry.value.isNotEmpty)
        .map(
          (entry) => {
            'meal': entry.key,
            'details': entry.value,
          },
        )
        .toList();

    return {
      'datetime':
          history['dateAdded']?.toString() ?? DateTime.now().toIso8601String(),
      'selectedCalories': selectedCalories.toInt(),
      'targetCalories': 2000,
      'meals': meals,
    };
  }

  Future<void> _persistDayEntry(
      String dayVi, Map<String, dynamic> entry) async {
    final groupedMeals = entry['meals'] as List<dynamic>? ?? [];
    final serverMeals = <Map<String, dynamic>>[];

    for (final mealGroup in groupedMeals) {
      if (mealGroup is! Map) continue;

      final mealType = _toMealTypeValue(mealGroup['meal']?.toString());
      final details = mealGroup['details'] as List<dynamic>? ?? [];

      for (final dish in details) {
        if (dish is! Map) continue;

        serverMeals.add({
          'mealId': dish['_id'] ?? '',
          'mealName': dish['name'] ?? '',
          'mealType': mealType,
          'ingredients': dish['ingredients'] ?? [],
          'calories': dish['calories'] ?? 0,
          'protein': dish['protein'] ?? 0,
          'fat': dish['fat'] ?? 0,
          'carbs': dish['carbs'] ?? 0,
          'image_url': dish['image_url'],
        });
      }
    }

    if (serverMeals.isEmpty) {
      await (widget.deleteDayHistoryRequest?.call(_toEnglishDay(dayVi)) ??
          ApiClient.delete(
            '/meal-history/me/${_toEnglishDay(dayVi)}',
            authenticated: true,
          ));
      return;
    }

    final payload = {
      'day': _toEnglishDay(dayVi),
      'meals': serverMeals,
    };
    final response = await (widget.saveMealHistoryRequest?.call(payload) ??
        ApiClient.post(
          '/meal-history',
          authenticated: true,
          body: json.encode(payload),
        ));

    if (response.statusCode != 200) {
      throw Exception('Không thể lưu meal history');
    }
  }

  Future<void> _fetchAvailableDishes() async {
    try {
      final response = await (widget.fetchAvailableDishesRequest?.call() ??
          ApiClient.get('/meals'));

      if (mounted) {
        if (response.statusCode == 200) {
          setState(() {
            _allAvailableDishes =
                json.decode(response.body).cast<Map<String, dynamic>>();
            _isLoadingDishes = false;
          });
        } else {
          setState(() {
            _isLoadingDishes = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingDishes = false;
        });
      }
    }
  }

  Future<void> loadWeeklyHistory() async {
    setState(() {
      _isLoadingHistory = true;
    });

    Map<String, List<dynamic>> result = {};

    try {
      final response = await (widget.fetchWeeklyHistoryRequest?.call() ??
          ApiClient.get(
            '/meal-history/me',
            authenticated: true,
          ));

      if (response.statusCode == 200) {
        final histories = List<Map<String, dynamic>>.from(
          json.decode(response.body),
        );

        for (final history in histories) {
          final dayVi = _toVietnameseDay(history['day']?.toString());
          result[dayVi] = [_buildEntryFromServerHistory(history)];
        }
      }
    } catch (e) {
      // Ignore and show empty state.
    }

    if (mounted) {
      setState(() {
        weeklyMeals = result;
        _isLoadingHistory = false;
      });
    }
  }

  Future<void> deleteDayHistory(String day) async {
    final response = await (widget.deleteDayHistoryRequest?.call(
          _toEnglishDay(day),
        ) ??
        ApiClient.delete(
          '/meal-history/me/${_toEnglishDay(day)}',
          authenticated: true,
        ));

    if (response.statusCode != 200) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể xóa dữ liệu ngày này.')),
      );
      return;
    }

    if (mounted) {
      setState(() {
        weeklyMeals.remove(day);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã xóa dữ liệu ngày $day')),
      );
    }
  }

  num _recalculateEntryCalories(List<dynamic> meals) {
    num newTotalCalories = 0;
    for (var mealGroup in meals) {
      final details = mealGroup['details'] as List?;
      if (details != null) {
        for (var dish in details) {
          newTotalCalories += dish['calories'] ?? 0;
        }
      }
    }
    return newTotalCalories;
  }

  Future<void> updateMealGroup(String day, int entryIndex, String mealGroupName,
      {bool isDelete = false, List<Map<String, dynamic>>? newDishes}) async {
    List<dynamic> entries = weeklyMeals[day] ?? [];
    if (entryIndex < 0 || entryIndex >= entries.length) return;

    var entry = entries[entryIndex];
    List<dynamic> currentMeals = entry['meals'] as List<dynamic>;

    int mealGroupIndex =
        currentMeals.indexWhere((meal) => meal['meal'] == mealGroupName);

    if (isDelete) {
      if (mealGroupIndex != -1) {
        currentMeals.removeAt(mealGroupIndex);
      }
    } else if (newDishes != null && newDishes.isNotEmpty) {
      List<Map<String, dynamic>> dishesWithIngredients = newDishes.map((dish) {
        return {
          ...dish,
          'ingredients': dish['ingredients'] ?? [],
        };
      }).toList();

      if (mealGroupIndex != -1) {
        List<dynamic> existingDetails =
            currentMeals[mealGroupIndex]['details'] as List<dynamic>;
        existingDetails.addAll(dishesWithIngredients);
      } else {
        currentMeals
            .add({'meal': mealGroupName, 'details': dishesWithIngredients});
      }
    }

    num newTotalCalories = _recalculateEntryCalories(currentMeals);

    entry['meals'] = currentMeals;
    entry['selectedCalories'] = newTotalCalories.toInt();

    try {
      await _persistDayEntry(day, Map<String, dynamic>.from(entry));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể cập nhật meal history: $error')),
      );
      return;
    }

    if (!mounted) return;

    await loadWeeklyHistory();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(
              isDelete ? 'Đã xóa bữa ăn.' : 'Đã thêm món mới thành công.')),
    );
  }

  Future<void> deleteDishFromMeal(
      String day, int entryIndex, String mealGroupName, int dishIndex) async {
    List<dynamic> entries = weeklyMeals[day] ?? [];
    if (entryIndex < 0 || entryIndex >= entries.length) return;

    var entry = entries[entryIndex];
    List<dynamic> currentMeals = entry['meals'] as List<dynamic>;

    int mealGroupIndex =
        currentMeals.indexWhere((meal) => meal['meal'] == mealGroupName);

    if (mealGroupIndex != -1) {
      List<dynamic> existingDetails =
          currentMeals[mealGroupIndex]['details'] as List<dynamic>;

      if (dishIndex >= 0 && dishIndex < existingDetails.length) {
        existingDetails.removeAt(dishIndex);

        if (existingDetails.isEmpty) {
          currentMeals.removeAt(mealGroupIndex);
        }

        num newTotalCalories = _recalculateEntryCalories(currentMeals);
        entry['meals'] = currentMeals;
        entry['selectedCalories'] = newTotalCalories.toInt();

        try {
          await _persistDayEntry(day, Map<String, dynamic>.from(entry));
        } catch (error) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Không thể cập nhật meal history: $error')),
          );
          return;
        }

        if (mounted) {
          await loadWeeklyHistory();
        }
        return;
      }
    }
  }

  void _showDishSelectionDialog(
      String day, int entryIndex, String mealGroupName) async {
    if (_isLoadingDishes) return;

    Set<dynamic> selectedDishes = {};

    final result = await showDialog<Set<dynamic>>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
          return AlertDialog(
            backgroundColor: AppColors.cardLight,
            title: Text('Add to $mealGroupName',
                style: const TextStyle(color: AppColors.textPrimary)),
            content: SizedBox(
              width: double.maxFinite,
              height: 400,
              child: ListView.builder(
                itemCount: _allAvailableDishes.length,
                itemBuilder: (context, index) {
                  final dish = _allAvailableDishes[index];
                  final isSelected = selectedDishes.contains(dish);
                  return CheckboxListTile(
                    activeColor: AppColors.primary,
                    title: Text(dish['name'] as String? ?? '---',
                        style: const TextStyle(color: AppColors.textPrimary)),
                    subtitle: Text('${dish['calories']} kcal',
                        style: const TextStyle(color: AppColors.textSecondary)),
                    value: isSelected,
                    onChanged: (bool? value) {
                      setState(() {
                        if (value == true) {
                          selectedDishes.add(dish);
                        } else {
                          selectedDishes.remove(dish);
                        }
                      });
                    },
                  );
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel',
                    style: TextStyle(color: AppColors.textSecondary)),
              ),
              NeuButton(
                onTap: () {
                  if (selectedDishes.isNotEmpty) {
                    Navigator.pop(context, selectedDishes);
                  }
                },
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: const Text('Add',
                    style: TextStyle(
                        color: AppColors.primary, fontWeight: FontWeight.bold)),
              ),
            ],
          );
        });
      },
    );

    if (result != null && result.isNotEmpty) {
      List<Map<String, dynamic>> newDishes =
          result.map((dish) => dish as Map<String, dynamic>).toList();
      await updateMealGroup(day, entryIndex, mealGroupName,
          newDishes: newDishes);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Daily Log',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        actions: [
          IconButton(
            icon:
                const Icon(Icons.calendar_today, color: AppColors.textPrimary),
            onPressed: () {},
            tooltip: 'Calendar',
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildDateSelector(),
            Expanded(
              child: _isLoadingHistory
                  ? const Center(
                      child:
                          CircularProgressIndicator(color: AppColors.primary))
                  : _buildDailyLogForSelectedDay(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateSelector() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: SizedBox(
        height: 80,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: 7,
          itemBuilder: (context, index) {
            final isActive = _selectedDayIndex == index;
            final dayEn = weekdaysEn[index];
            DateTime now = DateTime.now();
            DateTime dayDate =
                now.subtract(Duration(days: now.weekday - 1 - index));

            return GestureDetector(
              onTap: () => setState(() => _selectedDayIndex = index),
              child: Padding(
                padding: const EdgeInsets.only(right: 12.0),
                child:
                    _buildDateColumn(dayEn, dayDate.day.toString(), isActive),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDateColumn(String day, String date, bool isActive) {
    if (isActive) {
      return NeuCard(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        width: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(day,
                style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(date,
                style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Container(
                width: 4,
                height: 4,
                decoration: const BoxDecoration(
                    color: AppColors.primary, shape: BoxShape.circle)),
          ],
        ),
      );
    }
    return SizedBox(
      width: 60,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(day,
              style: const TextStyle(
                  color: AppColors.textTertiary,
                  fontSize: 12,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          Text(date,
              style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildDailyLogForSelectedDay() {
    final dayVi = weekdaysVi[_selectedDayIndex];
    final entries = weeklyMeals[dayVi];

    if (entries == null || entries.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.restaurant_menu,
                size: 60, color: AppColors.textTertiary),
            SizedBox(height: 16),
            Text(
              'No meal history for this day',
              style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
    }

    // Assuming we display the first entry of the day if there are multiple entries
    final entry = entries.first;
    final meals = entry['meals'] as List;
    final selectedCalories = entry['selectedCalories'] ?? 0;
    final targetCalories = entry['targetCalories'] ?? 2000;

    // Calculate Macros
    double totalProtein = 0;
    double totalCarbs = 0;
    double totalFat = 0;
    for (var group in meals) {
      final details = group['details'] as List?;
      if (details != null) {
        for (var dish in details) {
          totalProtein += (dish['protein'] ?? 0);
          totalCarbs += (dish['carbs'] ?? 0);
          totalFat += (dish['fat'] ?? 0);
        }
      }
    }

    // Rough conversion to display macro ratio
    double totalMacros = totalProtein + totalCarbs + totalFat;
    if (totalMacros == 0) totalMacros = 1;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          _buildCaloriesProgress(selectedCalories, targetCalories, totalProtein,
              totalCarbs, totalFat, totalMacros),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                icon: const Icon(Icons.delete_outline,
                    color: Colors.red, size: 18),
                label: const Text('Clear Day',
                    style: TextStyle(color: Colors.red)),
                onPressed: () => deleteDayHistory(dayVi),
              ),
            ],
          ),
          ...meals.map((group) {
            return _buildMealSection(
                dayVi, 0, group['meal'], group['details'] as List);
          }),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _buildCaloriesProgress(num consumed, num target, double protein,
      double carbs, double fat, double totalMacros) {
    double progress = consumed / (target > 0 ? target : 1);
    if (progress > 1) progress = 1;

    int percent = (progress * 100).toInt();

    return NeuCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Calories Consumed',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 14)),
                  const SizedBox(height: 4),
                  RichText(
                    text: TextSpan(
                      text: '$consumed',
                      style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary),
                      children: [
                        TextSpan(
                            text: ' / $target kcal',
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.normal,
                                color: AppColors.textTertiary)),
                      ],
                    ),
                  ),
                ],
              ),
              Text('$percent%',
                  style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 16),
          LinearProgressIndicator(
              value: progress,
              backgroundColor: AppColors.backgroundLight,
              color: AppColors.primary,
              minHeight: 12,
              borderRadius: BorderRadius.circular(6)),
          const SizedBox(height: 24),
          Row(
            children: [
              _buildMacroBar(
                  'PRO', AppColors.protein, protein / totalMacros, protein),
              const SizedBox(width: 12),
              _buildMacroBar(
                  'CRB', AppColors.carbs, carbs / totalMacros, carbs),
              const SizedBox(width: 12),
              _buildMacroBar('FAT', AppColors.fat, fat / totalMacros, fat),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildMacroBar(
      String label, Color color, double value, double amount) {
    if (value.isNaN || value.isInfinite) value = 0;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textTertiary,
                    letterSpacing: 1.0)),
            Text('${amount.toStringAsFixed(0)}g',
                style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textSecondary)),
          ]),
          const SizedBox(height: 6),
          LinearProgressIndicator(
              value: value,
              backgroundColor: AppColors.backgroundLight,
              color: color,
              minHeight: 6,
              borderRadius: BorderRadius.circular(3)),
        ],
      ),
    );
  }

  Widget _buildMealSection(
      String dayVi, int entryIndex, String titleVi, List<dynamic> dishes) {
    String titleEn = titleVi;
    IconData icon = Icons.restaurant;
    if (titleVi.toLowerCase().contains('sáng')) {
      titleEn = 'Breakfast';
      icon = Icons.breakfast_dining;
    }
    if (titleVi.toLowerCase().contains('trưa')) {
      titleEn = 'Lunch';
      icon = Icons.lunch_dining;
    }
    if (titleVi.toLowerCase().contains('tối')) {
      titleEn = 'Dinner';
      icon = Icons.dinner_dining;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(titleEn,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary)),
            NeuIconButton(
              icon: const Icon(Icons.add, color: AppColors.primary, size: 18),
              onTap: () => _showDishSelectionDialog(dayVi, entryIndex, titleVi),
              width: 36,
              height: 36,
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (dishes.isEmpty)
          _buildEmptyMealState('No foods logged')
        else
          ...dishes.asMap().entries.map((entry) {
            int dishIndex = entry.key;
            var dish = entry.value;
            return _buildMealItem(
              dish['name'] ?? 'Unnamed',
              '${dish['protein']}g P • ${dish['carbs']}g C • ${dish['fat']}g F',
              '${dish['calories']} kcal',
              icon,
              onDelete: () =>
                  deleteDishFromMeal(dayVi, entryIndex, titleVi, dishIndex),
            );
          }),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildMealItem(
      String title, String subtitle, String calories, IconData icon,
      {required VoidCallback onDelete}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: NeuCard(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: AppColors.textPrimary),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textSecondary)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(calories,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.primary)),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: onDelete,
                  child: const Icon(Icons.close,
                      size: 16, color: AppColors.textTertiary),
                )
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyMealState(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32),
      decoration: BoxDecoration(
        color: AppColors.backgroundLight,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: Colors.grey.shade300,
            style: BorderStyle.solid,
            width: 2), // Fallback for dashed
      ),
      child: Column(
        children: [
          Icon(Icons.restaurant,
              color: AppColors.textTertiary.withValues(alpha: 0.4), size: 32),
          const SizedBox(height: 12),
          Text(text,
              style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 14)),
        ],
      ),
    );
  }
}
