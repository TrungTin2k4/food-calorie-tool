import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../core/network/api_client.dart';
import '../../theme/app_colors.dart';
import '../../widgets/neu_components.dart';
import '../workout/food_detail_screen.dart';
import 'meal_history_screen.dart';
import 'meal_suggestion_screen.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({
    super.key,
    this.autoLoadOnInit = true,
    this.initialSelectedDayIndex,
    this.initialWeeklyPlan,
    this.fetchWeeklyHistoryRequest,
    this.mealHistoryBuilder,
    this.mealSuggestionBuilder,
    this.detailScreenBuilder,
  });

  final bool autoLoadOnInit;
  final int? initialSelectedDayIndex;
  final Map<String, Map<String, dynamic>>? initialWeeklyPlan;
  final Future<http.Response> Function()? fetchWeeklyHistoryRequest;
  final Widget Function(int initialSelectedDayIndex)? mealHistoryBuilder;
  final Widget Function()? mealSuggestionBuilder;
  final Widget Function(Map<dynamic, dynamic> meal)? detailScreenBuilder;

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  final List<String> _daysShort = const [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun'
  ];
  final List<String> _daysVi = const [
    'Thứ 2',
    'Thứ 3',
    'Thứ 4',
    'Thứ 5',
    'Thứ 6',
    'Thứ 7',
    'Chủ nhật',
  ];

  int _selectedDayIndex = 0;
  bool _isLoading = true;
  String? _errorMessage;
  Map<String, Map<String, dynamic>> _weeklyPlan = {};

  @override
  void initState() {
    super.initState();
    _selectedDayIndex =
        widget.initialSelectedDayIndex ?? DateTime.now().weekday - 1;
    _weeklyPlan = widget.initialWeeklyPlan != null
        ? Map<String, Map<String, dynamic>>.from(widget.initialWeeklyPlan!)
        : {};
    _isLoading = widget.autoLoadOnInit && widget.initialWeeklyPlan == null;

    if (widget.autoLoadOnInit && widget.initialWeeklyPlan == null) {
      _loadWeeklyPlan();
    }
  }

  Future<void> _loadWeeklyPlan() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await (widget.fetchWeeklyHistoryRequest?.call() ??
          ApiClient.get(
            '/meal-history/me',
            authenticated: true,
          ));

      if (response.statusCode != 200) {
        throw Exception('Không thể tải weekly meal plan');
      }

      final histories =
          List<Map<String, dynamic>>.from(json.decode(response.body));
      final weeklyPlan = <String, Map<String, dynamic>>{};

      for (final history in histories) {
        final dayVi = _toVietnameseDay(history['day']?.toString());
        weeklyPlan[dayVi] = _buildDayPlanFromHistory(history);
      }

      if (!mounted) return;
      setState(() {
        _weeklyPlan = weeklyPlan;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Map<String, dynamic> _buildDayPlanFromHistory(Map<String, dynamic> history) {
    final sections = <String, List<Map<String, dynamic>>>{
      'Breakfast': [],
      'Lunch': [],
      'Dinner': [],
    };

    double selectedCalories = 0;
    final meals = history['meals'];

    if (meals is List) {
      for (final item in meals) {
        if (item is! Map) continue;

        final mealType = _toMealSectionLabel(item['mealType']?.toString());
        final mealId = item['mealId'];

        final meal = <String, dynamic>{
          '_id': mealId is Map ? mealId['_id'] : mealId,
          'name': item['mealName'] ?? 'Unnamed Dish',
          'ingredients': item['ingredients'] ?? [],
          'ingredientItems': item['ingredientItems'] ?? const [],
          'calories': item['calories'] ?? 0,
          'protein': item['protein'] ?? 0,
          'fat': item['fat'] ?? 0,
          'carbs': item['carbs'] ?? 0,
          'image_url': item['image_url'],
        };

        sections.putIfAbsent(mealType, () => []).add(meal);
        selectedCalories += (item['calories'] as num?)?.toDouble() ?? 0;
      }
    }

    return {
      'day': history['day'],
      'dateAdded':
          history['dateAdded']?.toString() ?? DateTime.now().toIso8601String(),
      'selectedCalories': selectedCalories,
      'mealCount':
          sections.values.fold<int>(0, (sum, items) => sum + items.length),
      'sections': sections,
    };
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

    return mapping[(dayEn ?? '').toLowerCase()] ?? 'Thứ 2';
  }

  String _toMealSectionLabel(String? mealType) {
    switch ((mealType ?? '').toLowerCase()) {
      case 'breakfast':
        return 'Breakfast';
      case 'dinner':
        return 'Dinner';
      case 'lunch':
      default:
        return 'Lunch';
    }
  }

  Map<String, dynamic>? get _selectedPlan =>
      _weeklyPlan[_daysVi[_selectedDayIndex]];

  Future<void> _openMealHistory() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            widget.mealHistoryBuilder?.call(_selectedDayIndex) ??
            MealHistoryScreen(initialSelectedDayIndex: _selectedDayIndex),
      ),
    );

    await _loadWeeklyPlan();
  }

  Future<void> _openMealSuggestion() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            widget.mealSuggestionBuilder?.call() ??
            const MealSuggestionScreen(),
      ),
    );

    await _loadWeeklyPlan();
  }

  void _openMealDetail(Map<dynamic, dynamic> meal) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            widget.detailScreenBuilder?.call(meal) ??
            FoodDetailScreen(meal: meal),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Weekly Meal Plan',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: NeuIconButton(
              icon: const Icon(Icons.receipt_long,
                  color: AppColors.primary, size: 20),
              onTap: _openMealHistory,
              width: 40,
              height: 40,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: NeuIconButton(
              icon: const Icon(Icons.auto_awesome,
                  color: AppColors.primary, size: 20),
              onTap: _openMealSuggestion,
              width: 40,
              height: 40,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _loadWeeklyPlan,
          child: Column(
            children: [
              const SizedBox(height: 8),
              _buildSummaryCard(),
              const SizedBox(height: 12),
              _buildDaysScroller(),
              const SizedBox(height: 8),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child:
                            CircularProgressIndicator(color: AppColors.primary),
                      )
                    : _errorMessage != null
                        ? _buildErrorState()
                        : _buildSelectedDayContent(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard() {
    final selectedPlan = _selectedPlan;
    final calories =
        (selectedPlan?['selectedCalories'] as num?)?.toDouble() ?? 0;
    final mealCount = (selectedPlan?['mealCount'] as int?) ?? 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: NeuCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _daysVi[_selectedDayIndex],
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              selectedPlan == null
                  ? 'No meals planned yet. Build your day from suggestions or the daily log.'
                  : '$mealCount dishes planned • ${calories.toStringAsFixed(0)} kcal total',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: NeuButton(
                    onTap: _openMealHistory,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: const Text(
                      'Open Daily Log',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PrimaryButton(
                    text: 'Generate Plan',
                    onTap: _openMealSuggestion,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDaysScroller() {
    return SizedBox(
      height: 92,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: _daysShort.length,
        itemBuilder: (context, index) {
          final isSelected = index == _selectedDayIndex;
          final hasPlan = _weeklyPlan.containsKey(_daysVi[index]);

          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () => setState(() => _selectedDayIndex = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 68,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary.withValues(alpha: 0.1)
                      : AppColors.cardLight,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.backgroundLight,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _daysShort[index],
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isSelected
                            ? AppColors.primaryDark
                            : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _daysVi[index].replaceFirst('Thứ ', ''),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textTertiary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: hasPlan
                            ? AppColors.primary
                            : AppColors.textTertiary.withValues(alpha: 0.25),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildErrorState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        NeuCard(
          child: Column(
            children: [
              const Icon(Icons.error_outline, size: 40, color: Colors.red),
              const SizedBox(height: 12),
              Text(
                _errorMessage ?? 'Something went wrong.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                text: 'Retry',
                onTap: _loadWeeklyPlan,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSelectedDayContent() {
    final selectedPlan = _selectedPlan;

    if (selectedPlan == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          NeuCard(
            child: Column(
              children: [
                const Icon(
                  Icons.event_note,
                  color: AppColors.textTertiary,
                  size: 48,
                ),
                const SizedBox(height: 12),
                const Text(
                  'No meals scheduled for this day',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Generate a suggestion or open Daily Log to build your plan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: NeuButton(
                        onTap: _openMealHistory,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: const Text(
                          'Daily Log',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PrimaryButton(
                        text: 'Meal Suggestion',
                        onTap: _openMealSuggestion,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    }

    final sections = (selectedPlan['sections'] as Map).map(
      (key, value) => MapEntry(
        key.toString(),
        List<Map<String, dynamic>>.from(value as List),
      ),
    );

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        _buildMacroSummary(selectedPlan),
        const SizedBox(height: 20),
        ...sections.entries.map((entry) => Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: _buildMealSection(entry.key, entry.value),
            )),
      ],
    );
  }

  Widget _buildMacroSummary(Map<String, dynamic> selectedPlan) {
    final sections = Map<String, List<Map<String, dynamic>>>.from(
      selectedPlan['sections'] as Map,
    );
    double protein = 0;
    double carbs = 0;
    double fat = 0;

    for (final meals in sections.values) {
      for (final meal in meals) {
        protein += (meal['protein'] as num?)?.toDouble() ?? 0;
        carbs += (meal['carbs'] as num?)?.toDouble() ?? 0;
        fat += (meal['fat'] as num?)?.toDouble() ?? 0;
      }
    }

    return NeuCard(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Expanded(
              child:
                  _buildMacroStat('Protein', '${protein.toStringAsFixed(0)}g')),
          Container(width: 1, height: 36, color: AppColors.backgroundLight),
          Expanded(
              child: _buildMacroStat('Carbs', '${carbs.toStringAsFixed(0)}g')),
          Container(width: 1, height: 36, color: AppColors.backgroundLight),
          Expanded(child: _buildMacroStat('Fat', '${fat.toStringAsFixed(0)}g')),
        ],
      ),
    );
  }

  Widget _buildMacroStat(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textTertiary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
      ],
    );
  }

  Widget _buildMealSection(String title, List<Map<String, dynamic>> meals) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            if (meals.isNotEmpty)
              Text(
                '${meals.length} item${meals.length == 1 ? '' : 's'}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textTertiary,
                  letterSpacing: 1,
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (meals.isEmpty)
          NeuCard(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                const Icon(Icons.restaurant_outlined,
                    color: AppColors.textTertiary),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'No meal planned in this section yet.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
                TextButton(
                  onPressed: _openMealSuggestion,
                  child: const Text('Plan'),
                ),
              ],
            ),
          )
        else
          ...meals.map(
            (meal) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: NeuCard(
                onTap: () => _openMealDetail(meal),
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.fastfood,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            meal['name']?.toString() ?? 'Unnamed dish',
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${meal['calories'] ?? 0} kcal • ${(meal['ingredientItems'] as List?)?.length ?? (meal['ingredients'] as List?)?.length ?? 0} ingredients',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: AppColors.textTertiary,
                      size: 16,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
