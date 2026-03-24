// lib/screens/home/meal_suggestion_screen.dart
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/services/meal_interaction_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/neu_components.dart';
import '../workout/food_detail_screen.dart';

class MealSuggestionScreen extends StatefulWidget {
  final double? weight;
  final double? height;
  final bool autoFetchOnInit;
  final List? initialMeals;
  final String? initialErrorMessage;
  final int? initialTargetCaloriesPerDay;
  final String? initialGoal;
  final double? initialBmi;
  final double initialTargetWeeklyCalories;
  final double initialWeeklyCalorieBalance;
  final Future<SharedPreferences> Function()? preferencesOverride;
  final Future<http.Response> Function(Map<String, dynamic> payload)?
      suggestMealsRequest;
  final Future<http.Response> Function()? mealHistoryRequest;
  final Future<http.Response> Function(Map<String, dynamic> payload)?
      saveMealHistoryRequest;
  final Widget Function(Map<dynamic, dynamic> meal)? detailScreenBuilder;

  const MealSuggestionScreen({
    super.key,
    this.weight,
    this.height,
    this.autoFetchOnInit = true,
    this.initialMeals,
    this.initialErrorMessage,
    this.initialTargetCaloriesPerDay,
    this.initialGoal,
    this.initialBmi,
    this.initialTargetWeeklyCalories = 0.0,
    this.initialWeeklyCalorieBalance = 0.0,
    this.preferencesOverride,
    this.suggestMealsRequest,
    this.mealHistoryRequest,
    this.saveMealHistoryRequest,
    this.detailScreenBuilder,
  });

  @override
  MealSuggestionScreenState createState() => MealSuggestionScreenState();
}

class MealSuggestionScreenState extends State<MealSuggestionScreen> {
  List meals = [];
  bool isLoading = true;
  String? errorMessage;
  int? targetCaloriesPerDay;
  String? _goal;
  double? _bmi;
  double _targetWeeklyCalories = 0.0;
  double _weeklyCalorieBalance = 0.0;
  Set<String> _favoriteMealIds = <String>{};
  Map<String, String> _feedbackByMealId = <String, String>{};

  Future<SharedPreferences> _getPreferences() {
    return widget.preferencesOverride?.call() ??
        SharedPreferences.getInstance();
  }

  Future<http.Response> _requestSuggestions(Map<String, dynamic> payload) {
    return widget.suggestMealsRequest?.call(payload) ??
        ApiClient.post(
          '/suggest-meals',
          body: json.encode(payload),
        );
  }

  @override
  void initState() {
    super.initState();
    meals = widget.initialMeals ?? [];
    errorMessage = widget.initialErrorMessage;
    targetCaloriesPerDay = widget.initialTargetCaloriesPerDay;
    _goal = widget.initialGoal;
    _bmi = widget.initialBmi;
    _targetWeeklyCalories = widget.initialTargetWeeklyCalories;
    _weeklyCalorieBalance = widget.initialWeeklyCalorieBalance;
    isLoading = widget.autoFetchOnInit;

    if (widget.autoFetchOnInit) {
      fetchMeals();
    }

    _loadMealInteractions();
  }

  Future<void> _loadMealInteractions() async {
    try {
      final data = await MealInteractionService.fetchInteractions();
      final favoriteIds =
          List<String>.from(data['favoriteMealIds'] ?? const []);
      final feedbackMap =
          Map<String, dynamic>.from(data['feedbackByMealId'] ?? const {});

      if (!mounted) return;
      setState(() {
        _favoriteMealIds = favoriteIds.toSet();
        _feedbackByMealId = feedbackMap.map((key, value) => MapEntry(
              key,
              value is Map<String, dynamic>
                  ? (value['sentiment']?.toString() ?? '')
                  : (value as Map)['sentiment']?.toString() ?? '',
            ));
      });
    } catch (_) {
      // Ignore dashboard interaction sync failures.
    }
  }

  Future<void> _toggleFavorite(dynamic dish) async {
    final mealId = dish['_id']?.toString();
    if (mealId == null || mealId.isEmpty) return;

    final isFavorite = _favoriteMealIds.contains(mealId);

    setState(() {
      if (isFavorite) {
        _favoriteMealIds.remove(mealId);
      } else {
        _favoriteMealIds.add(mealId);
      }
    });

    try {
      final result = await MealInteractionService.toggleFavorite(mealId,
          isFavorite: !isFavorite);
      if (!mounted) return;
      setState(() {
        if (result['isFavorite'] == true) {
          _favoriteMealIds.add(mealId);
        } else {
          _favoriteMealIds.remove(mealId);
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (isFavorite) {
          _favoriteMealIds.add(mealId);
        } else {
          _favoriteMealIds.remove(mealId);
        }
      });
    }
  }

  Future<double> _calculateWeeklyCaloriesEaten() async {
    double total = 0.0;
    try {
      final response = await (widget.mealHistoryRequest?.call() ??
          ApiClient.get(
            '/meal-history/me',
            authenticated: true,
          ));

      if (response.statusCode == 200) {
        final histories = List<Map<String, dynamic>>.from(
          json.decode(response.body),
        );

        for (final history in histories) {
          final meals = history['meals'];
          if (meals is! List) continue;

          for (final meal in meals) {
            if (meal is Map<String, dynamic>) {
              total += (meal['calories'] as num?)?.toDouble() ?? 0.0;
            }
          }
        }
      }
    } catch (e) {
      // Ignore server errors and fall back to 0.
    }

    return total;
  }

  Future<void> fetchMeals({int? overrideCalories}) async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      SharedPreferences prefs = await _getPreferences();

      final weight = widget.weight ?? prefs.getDouble('weight') ?? 80;
      final height = prefs.getDouble('height') ?? 170;
      final activityLevel = prefs.getString('activity_level') ?? 'infrequent';
      final age = prefs.getInt('age') ?? 30;
      final gender = prefs.getString('gender') ?? 'male';

      final dislikes = {
        'dislikedMeals': prefs.getStringList('dislikedMeals') ?? [],
        'dislikedGroups': prefs.getStringList('dislikedGroups') ?? [],
        'dislikedIngredients': prefs.getStringList('dislikedIngredients') ?? [],
        'dislikedBreakfastGroups':
            prefs.getStringList('dislikedBreakfastGroups') ?? [],
        'dislikedLunchGroups': prefs.getStringList('dislikedLunchGroups') ?? [],
        'dislikedDinnerGroups':
            prefs.getStringList('dislikedDinnerGroups') ?? [],
      };

      final tempResponse = await _requestSuggestions({
        'weight': weight,
        'height': height,
        'activity_level': activityLevel,
        'age': age,
        'gender': gender,
        'dislikes': {},
      });

      int defaultDailyTarget = 2000;
      if (tempResponse.statusCode == 200) {
        final tempData = json.decode(tempResponse.body);
        defaultDailyTarget = tempData['targetCaloriesPerDay'] as int? ?? 2000;
      }

      final double targetWeeklyCalories = defaultDailyTarget * 7.0;
      final double eatenWeeklyCalories = await _calculateWeeklyCaloriesEaten();
      final double remainingBalance =
          targetWeeklyCalories - eatenWeeklyCalories;

      int caloriesToRequest = defaultDailyTarget;

      if (!mounted) return;

      if (overrideCalories != null) {
        caloriesToRequest = overrideCalories;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  'Đang gợi ý cho Calo Mục tiêu: $caloriesToRequest kcal')),
        );
      }

      setState(() {
        _targetWeeklyCalories = targetWeeklyCalories;
        _weeklyCalorieBalance = remainingBalance;
      });

      final response = await _requestSuggestions({
        'weight': weight,
        'height': height,
        'activity_level': activityLevel,
        'age': age,
        'gender': gender,
        'dislikes': dislikes,
        'overrideTargetCalories': caloriesToRequest,
      });

      if (mounted) {
        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          if (data['meals'] is List) {
            final mealList = data['meals'] as List? ?? [];
            setState(() {
              meals = mealList;
              targetCaloriesPerDay =
                  data['targetCaloriesPerDay'] as int? ?? caloriesToRequest;
              _goal = data['goal'] as String?;
              _bmi = double.tryParse(data['bmi'].toString());
              isLoading = false;
            });
          } else {
            setState(() {
              meals = [];
              errorMessage =
                  'Dữ liệu "meals" từ server không phải là danh sách';
              isLoading = false;
            });
          }
        } else {
          setState(() {
            errorMessage =
                'Lỗi server: ${response.statusCode} - ${response.body}';
            isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          errorMessage = 'Không thể kết nối tới server: $e';
        });
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> addMealsToDay(String day) async {
    if (meals.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không có thực đơn để lưu!')),
      );
      return;
    }

    try {
      final mealTypeMapping = {
        'bữa sáng': 'breakfast',
        'bữa chiều': 'lunch',
        'bữa trưa': 'lunch',
        'bữa tối': 'dinner',
      };

      List<Map<String, dynamic>> serverMeals = [];

      for (var mealGroup in meals) {
        final mealTypeVi =
            mealGroup['meal']?.toString().toLowerCase() ?? 'unknown';
        final mealType = mealTypeMapping[mealTypeVi] ?? 'lunch';
        final details = mealGroup['details'] as List? ?? [];

        for (var dish in details) {
          serverMeals.add({
            'mealId': dish['_id'] ?? '',
            'mealName': dish['name'] ?? '',
            'mealType': mealType,
            'ingredients': dish['ingredientItems'] ?? dish['ingredients'] ?? [],
            'calories': dish['calories'] ?? 0,
            'protein': dish['protein'] ?? 0,
            'fat': dish['fat'] ?? 0,
            'carbs': dish['carbs'] ?? 0,
            'image_url': dish['image_url'],
          });
        }
      }

      final dayMapping = {
        'Thứ 2': 'monday',
        'Thứ 3': 'tuesday',
        'Thứ 4': 'wednesday',
        'Thứ 5': 'thursday',
        'Thứ 6': 'friday',
        'Thứ 7': 'saturday',
        'Chủ nhật': 'sunday',
      };

      final englishDay = dayMapping[day] ?? 'monday';

      final payload = {
        'day': englishDay,
        'meals': serverMeals,
      };
      final response = await (widget.saveMealHistoryRequest?.call(payload) ??
          ApiClient.post(
            '/meal-history',
            authenticated: true,
            body: json.encode(payload),
          ));

      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Đã thêm thực đơn vào $day')),
        );
        await fetchMeals();
        return;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể lưu thực đơn: $e')),
        );
      }
    }
  }

  void _showCalorieOverrideDialog() async {
    final TextEditingController controller = TextEditingController();
    final int? selectedCalories = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Điều chỉnh Calo hôm nay (Ngày bù trừ)'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
              hintText: "Nhập calo mục tiêu (vd: 1200 cho ngày bù)"),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () {
              final val = int.tryParse(controller.text);
              if (val != null) {
                Navigator.pop(context, val);
              }
            },
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );

    if (selectedCalories != null) {
      await fetchMeals(overrideCalories: selectedCalories);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'Đã cập nhật Calo cho ngày hôm nay thành $selectedCalories kcal.')),
      );
    }
  }

  int _calculateSelectedCalories(List meals) {
    num total = 0;
    for (var mealGroup in meals) {
      final details = mealGroup['details'] as List?;
      if (details != null) {
        for (var dish in details) {
          total += dish['calories'] ?? 0;
        }
      }
    }
    return total.toInt();
  }

  int _calculateMealCalories(List dishes) {
    return dishes
        .fold<num>(0, (sum, dish) => sum + (dish['calories'] ?? 0))
        .toInt();
  }

  void _showAddDialog() async {
    final weekdays = [
      "Thứ 2",
      "Thứ 3",
      "Thứ 4",
      "Thứ 5",
      "Thứ 6",
      "Thứ 7",
      "Chủ nhật"
    ];
    final selectedDay = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Thêm thực đơn vào ngày',
            style: TextStyle(color: AppColors.textPrimary)),
        backgroundColor: AppColors.background,
        children: weekdays
            .map((day) => SimpleDialogOption(
                  child: Text(day,
                      style: const TextStyle(color: AppColors.textPrimary)),
                  onPressed: () => Navigator.pop(context, day),
                ))
            .toList(),
      ),
    );
    if (selectedDay != null) {
      await addMealsToDay(selectedDay);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.energy_savings_leaf, color: AppColors.primary, size: 28),
            SizedBox(width: 8),
            Text(
              "Greeni",
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 24),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: AppColors.textSecondary),
            tooltip: 'Add meal to history',
            onPressed: meals.isEmpty ? null : _showAddDialog,
          ),
          IconButton(
            icon: const Icon(Icons.tune, color: AppColors.textSecondary),
            tooltip: 'Adjust calorie offset',
            onPressed: _showCalorieOverrideDialog,
          ),
          IconButton(
            icon: const Icon(Icons.notifications_none,
                color: AppColors.textSecondary, size: 28),
            onPressed: () {},
          ),
          const SizedBox(width: 8),
        ],
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: _buildBody(),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => fetchMeals(),
        tooltip: 'Refresh suggestions',
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.refresh, color: Colors.white),
      ),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary)),
            SizedBox(height: 10),
            Text('Loading meal suggestions...',
                style: TextStyle(fontSize: 16, color: AppColors.textSecondary)),
          ],
        ),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 40),
            const SizedBox(height: 10),
            Text(errorMessage!,
                style: const TextStyle(fontSize: 16, color: Colors.red),
                textAlign: TextAlign.center),
            const SizedBox(height: 20),
            NeuButton(
              onTap: () => fetchMeals(),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: const Text('Retry',
                  style: TextStyle(
                      color: AppColors.primary, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSearchBar(),
                const SizedBox(height: 16),
                _buildCategoriesScroll(),
                const SizedBox(height: 24),
                _buildStatsCard(),
                const SizedBox(height: 24),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Trending Meals',
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary)),
                    Text('See all',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary)),
                  ],
                ),
                const SizedBox(height: 16),
                ...meals.map((mealGroup) => _buildMealGroupCard(mealGroup)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
              color: AppColors.shadowLight,
              offset: Offset(4, 4),
              blurRadius: 8,
              spreadRadius: 1),
          BoxShadow(
              color: Colors.white,
              offset: Offset(-4, -4),
              blurRadius: 8,
              spreadRadius: 1),
        ],
      ),
      child: TextField(
        decoration: InputDecoration(
          hintText: "Search healthy meals",
          hintStyle:
              const TextStyle(color: AppColors.textTertiary, fontSize: 16),
          prefixIcon: const Icon(Icons.search, color: AppColors.textTertiary),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }

  Widget _buildCategoriesScroll() {
    final categories = ["Breakfast", "Lunch", "Dinner", "Snacks", "Beverage"];
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final isSelected = index == 0;
          return Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 24),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primary : AppColors.backgroundLight,
              borderRadius: BorderRadius.circular(12),
              boxShadow: isSelected
                  ? [
                      const BoxShadow(
                          color: AppColors.primaryDark,
                          offset: Offset(4, 4),
                          blurRadius: 8),
                      BoxShadow(
                          color: Colors.white.withValues(alpha: 0.2),
                          offset: const Offset(-2, -2),
                          blurRadius: 6),
                    ]
                  : [
                      const BoxShadow(
                          color: AppColors.shadowLight,
                          offset: Offset(4, 4),
                          blurRadius: 8),
                      const BoxShadow(
                          color: Colors.white,
                          offset: Offset(-4, -4),
                          blurRadius: 8),
                    ],
            ),
            alignment: Alignment.center,
            child: Text(
              categories[index],
              style: TextStyle(
                color: isSelected ? Colors.white : AppColors.textSecondary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                fontSize: 14,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatsCard() {
    return NeuCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('BMI: ${_bmi?.toStringAsFixed(2) ?? 'Unknown'}',
                  style: const TextStyle(
                      fontSize: 16,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.bold)),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                    _goal == "lose"
                        ? "Lose Weight"
                        : _goal == "gain"
                            ? "Gain Weight"
                            : "Maintain",
                    style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Weekly Target:',
                  style:
                      TextStyle(fontSize: 15, color: AppColors.textSecondary)),
              Text('${_targetWeeklyCalories.toStringAsFixed(0)} kcal',
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Daily Target:',
                  style:
                      TextStyle(fontSize: 15, color: AppColors.textSecondary)),
              Text('${targetCaloriesPerDay ?? 'Unknown'} kcal',
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary)),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _weeklyCalorieBalance >= 0
                  ? Colors.green.shade50
                  : Colors.red.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: _weeklyCalorieBalance >= 0
                      ? Colors.green.shade200
                      : Colors.red.shade200),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Weekly Balance:',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: _weeklyCalorieBalance >= 0
                        ? Colors.green[700]
                        : Colors.red[700],
                  ),
                ),
                Text(
                  '${_weeklyCalorieBalance.toStringAsFixed(0)} kcal',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _weeklyCalorieBalance >= 0
                        ? Colors.green[700]
                        : Colors.red[700],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
                'Selected Meal Total: ${_calculateSelectedCalories(meals)} kcal',
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary)),
          ),
        ],
      ),
    );
  }

  Widget _buildMealGroupCard(Map<String, dynamic> mealGroup) {
    final String groupNameVi = mealGroup['meal'] ?? 'Meal';
    final dishes = (mealGroup['details'] as List?) ?? [];
    final mealCalories = _calculateMealCalories(dishes);

    String englishGroupName = groupNameVi;
    if (groupNameVi.toLowerCase() == 'bữa sáng') englishGroupName = 'Breakfast';
    if (groupNameVi.toLowerCase() == 'bữa trưa') englishGroupName = 'Lunch';
    if (groupNameVi.toLowerCase() == 'bữa tối') englishGroupName = 'Dinner';

    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                englishGroupName,
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary),
              ),
              Text(
                '$mealCalories kcal',
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...dishes.map((dish) => Padding(
                padding: const EdgeInsets.only(bottom: 16.0),
                child: _buildMealCard(dish),
              )),
        ],
      ),
    );
  }

  Widget _buildMealCard(dynamic dish) {
    final mealId = dish['_id']?.toString() ?? '';
    final isFavorite = mealId.isNotEmpty && _favoriteMealIds.contains(mealId);
    final feedbackSentiment = _feedbackByMealId[mealId];

    return GestureDetector(
      onTap: () {
        final enrichedMeal = {
          ...Map<String, dynamic>.from(dish as Map),
          'isFavorite': isFavorite,
          'feedbackSentiment': feedbackSentiment,
        };
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                widget.detailScreenBuilder?.call(enrichedMeal) ??
                FoodDetailScreen(meal: enrichedMeal),
          ),
        );
      },
      child: NeuCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image Area
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AspectRatio(
                    aspectRatio: 16 / 10,
                    child: dish['image_url'] != null &&
                            dish['image_url'].toString().isNotEmpty
                        ? Image.network(
                            AppConfig.apiAssetUrl(dish['image_url'].toString()),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                _buildPlaceholderImage(),
                          )
                        : _buildPlaceholderImage(),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: GestureDetector(
                    onTap: () => _toggleFavorite(dish),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.9),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isFavorite ? Icons.favorite : Icons.favorite_border,
                        color:
                            isFavorite ? Colors.redAccent : AppColors.primary,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Content Area
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dish['name'] ?? 'Unnamed Dish',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'A healthy and delicious meal option loaded with nutrients to fuel your day.',
                    style:
                        TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildMacroChip('Protein ${dish['protein'] ?? 0}g',
                          AppColors.protein),
                      _buildMacroChip(
                          'Fat ${dish['fat'] ?? 0}g', AppColors.fat),
                      _buildMacroChip(
                          'Carbs ${dish['carbs'] ?? 0}g', AppColors.carbs),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMacroChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildPlaceholderImage() {
    return Container(
      color: Colors.grey.shade50,
      child: const Icon(Icons.restaurant, color: AppColors.textTertiary),
    );
  }
}
