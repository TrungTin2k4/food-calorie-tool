// lib/screens/home/family_budget_screen.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/network/api_client.dart';
import '../../theme/app_colors.dart';
import '../../widgets/neu_components.dart';

class FamilyBudgetScreen extends StatefulWidget {
  const FamilyBudgetScreen({
    super.key,
    this.autoLoadSavedDays = true,
    this.preferencesOverride,
    this.generateMenuRequest,
    this.mealDetailRequest,
    this.groceryListBuilder,
    this.savedFamilyMealsBuilder,
    this.initialWeeklyMenu,
    this.initialSavedDays,
    this.initialSavedDayDetails,
  });

  final bool autoLoadSavedDays;
  final Future<SharedPreferences> Function()? preferencesOverride;
  final Future<http.Response> Function(Map<String, dynamic> payload)?
      generateMenuRequest;
  final Future<http.Response> Function(String mealId)? mealDetailRequest;
  final Widget Function()? groceryListBuilder;
  final Widget Function()? savedFamilyMealsBuilder;
  final Map<String, Map<String, dynamic>>? initialWeeklyMenu;
  final List<String>? initialSavedDays;
  final List<Map<String, dynamic>>? initialSavedDayDetails;

  @override
  State<FamilyBudgetScreen> createState() => _FamilyBudgetScreenState();
}

class _FamilyBudgetScreenState extends State<FamilyBudgetScreen> {
  final TextEditingController _servingsController = TextEditingController();
  final TextEditingController _budgetController = TextEditingController();

  bool _isGeneratingMenu = false;
  String? _errorMessage;

  Map<String, Map<String, dynamic>> _weeklyMenu = {};

  final List<String> _weekdaysVi = const [
    "Thứ 2",
    "Thứ 3",
    "Thứ 4",
    "Thứ 5",
    "Thứ 6",
    "Thứ 7",
    "Chủ nhật",
  ];

  List<String> _savedDays = [];
  List<Map<String, dynamic>> _savedDayDetails = [];

  @override
  void initState() {
    super.initState();
    _weeklyMenu = widget.initialWeeklyMenu != null
        ? Map<String, Map<String, dynamic>>.from(widget.initialWeeklyMenu!)
        : {};
    _savedDays = widget.initialSavedDays != null
        ? List<String>.from(widget.initialSavedDays!)
        : [];
    _savedDayDetails = widget.initialSavedDayDetails != null
        ? List<Map<String, dynamic>>.from(widget.initialSavedDayDetails!)
        : [];

    if (widget.autoLoadSavedDays) {
      _loadSavedDays();
    }

    _loadPreferenceDefaults();
  }

  @override
  void dispose() {
    _servingsController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedDays() async {
    final prefs = await (widget.preferencesOverride?.call() ??
        SharedPreferences.getInstance());
    _savedDays = prefs.getStringList("saved_family_days") ?? [];

    final jsonStr = prefs.getString("saved_family_days_detail");
    if (jsonStr != null) {
      _savedDayDetails = List<Map<String, dynamic>>.from(json.decode(jsonStr));
    }

    setState(() {});
  }

  Future<void> _loadPreferenceDefaults() async {
    final prefs = await (widget.preferencesOverride?.call() ??
        SharedPreferences.getInstance());

    if (_servingsController.text.trim().isEmpty) {
      final familySize = prefs.getInt('family_size');
      if (familySize != null && familySize > 0) {
        _servingsController.text = familySize.toString();
      }
    }

    if (_budgetController.text.trim().isEmpty) {
      final weeklyBudget = prefs.getDouble('weekly_budget');
      if (weeklyBudget != null && weeklyBudget > 0) {
        _budgetController.text = weeklyBudget.toStringAsFixed(0);
      }
    }
  }

  Future<void> _toggleSaveDay(String day, Map<String, dynamic> data) async {
    final prefs = await (widget.preferencesOverride?.call() ??
        SharedPreferences.getInstance());

    if (_savedDays.contains(day)) {
      _savedDays.remove(day);
      _savedDayDetails.removeWhere((x) => x["day"] == day);
    } else {
      _savedDays.add(day);
      _savedDayDetails.add({"day": day, "data": data});
    }

    await prefs.setStringList("saved_family_days", _savedDays);
    await prefs.setString(
        "saved_family_days_detail", json.encode(_savedDayDetails));

    setState(() {});
  }

  String _formatPrice(num price) {
    if (price >= 1000000) {
      return "${(price / 1000000).toStringAsFixed(1)}M đ";
    } else if (price >= 1000) {
      return "${(price / 1000).toStringAsFixed(0)}k đ";
    }
    return "${price.toStringAsFixed(0)}đ";
  }

  String _formatPriceFull(num price) {
    final s = price.toStringAsFixed(0);
    final regex = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return '${s.replaceAllMapped(regex, (m) => '${m[1]}.')}đ';
  }

  Future<void> _generateFamilyMenu() async {
    final servings = int.tryParse(_servingsController.text.trim());
    final budgetStr =
        _budgetController.text.trim().replaceAll(".", "").replaceAll(",", "");

    // Default to a reasonable budget if empty or invalid for demo purposes
    final budget = num.tryParse(budgetStr) ?? (budgetStr.isEmpty ? 2000000 : 0);

    if (servings == null || servings <= 0) {
      setState(() => _errorMessage = "Invalid number of servings.");
      return;
    }
    if (budget <= 0) {
      setState(() => _errorMessage = "Invalid budget.");
      return;
    }

    // Set the controller text if it was empty but we used a default
    if (_budgetController.text.isEmpty) {
      _budgetController.text = "2000000";
    }

    setState(() {
      _isGeneratingMenu = true;
      _errorMessage = null;
    });

    try {
      final payload = {
        "familySize": servings,
        "weeklyBudget": budget,
      };
      final res = await (widget.generateMenuRequest?.call(payload) ??
          ApiClient.post(
            '/family/menu',
            body: json.encode(payload),
          ));

      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        final List<dynamic> days = data["days"];
        final temp = <String, Map<String, dynamic>>{};

        for (var d in days) {
          final dayKey = d["dayKeyVi"];
          temp[dayKey] = {
            "ingredientCount": d["ingredientCount"],
            "totalCost": d["totalCost"],
            "meals": d["meals"],
          };
        }

        for (var saved in _savedDayDetails) {
          final day = saved["day"];
          if (temp.containsKey(day)) {
            temp[day] = saved["data"];
          }
        }

        setState(() => _weeklyMenu = temp);
      } else {
        setState(() => _errorMessage = "Failed to generate menu.");
      }
    } catch (e) {
      setState(() => _errorMessage = "Connection error: $e");
    } finally {
      setState(() => _isGeneratingMenu = false);
    }
  }

  void _resetMenu() {
    setState(() => _weeklyMenu.clear());
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Reset 7-day menu")),
    );
  }

  Future<void> _showMealDetail(Map<String, dynamic> dish) async {
    final mealId = dish["mealId"] ?? dish["_id"];
    if (mealId == null) return;

    try {
      final res = await (widget.mealDetailRequest?.call(mealId.toString()) ??
          ApiClient.get('/meals/$mealId/ingredient-costs'));

      if (res.statusCode != 200) return;

      final data = json.decode(res.body);
      final ingredients = data["ingredients"];
      final totalCost = data["totalCostPerPerson"] as num? ?? 0;

      if (!mounted) return;

      showModalBottomSheet(
        context: context,
        backgroundColor: AppColors.background,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (ctx) {
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.7,
            builder: (_, controller) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dish["name"],
                      style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Total cost: ${_formatPriceFull(totalCost)}",
                      style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 16),
                    ),
                    const SizedBox(height: 24),
                    const Text("Ingredients:",
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 14)),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView.builder(
                        controller: controller,
                        itemCount: ingredients.length,
                        itemBuilder: (_, i) {
                          final ing = ingredients[i];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.cardLight,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text("${ing["original"]}",
                                      style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 14)),
                                ),
                                Text(
                                  _formatPriceFull(ing["price"] ?? 0),
                                  style: const TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    )
                  ],
                ),
              );
            },
          );
        },
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể tải chi tiết món ăn: $error')),
      );
    }
  }

  Future<void> _openSavedFamilyMeals() async {
    if (widget.savedFamilyMealsBuilder != null) {
      await Navigator.of(context).push(
        MaterialPageRoute(
            builder: (_) => widget.savedFamilyMealsBuilder!.call()),
      );
    } else {
      await AppNavigation.pushSavedFamilyPlans(context);
    }

    await _loadSavedDays();
  }

  Future<void> _openGroceryList() async {
    if (widget.groceryListBuilder != null) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => widget.groceryListBuilder!.call()),
      );
      return;
    }

    await AppNavigation.pushGroceryList(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_errorMessage != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: Colors.red.withValues(alpha: 0.3)),
                        ),
                        child: Text(_errorMessage!,
                            style: const TextStyle(color: Colors.red)),
                      ),

                    // Donut Chart if menu exists
                    if (_weeklyMenu.isNotEmpty) ...[
                      _buildDonutChart(),
                      const SizedBox(height: 32),
                    ],

                    _buildRecentGroceries(),
                    const SizedBox(height: 32),

                    NeuCard(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Family Plan Setup",
                            style: TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.bold,
                                fontSize: 18),
                          ),
                          const SizedBox(height: 20),
                          _buildInputField(
                            label: "Number of servings",
                            hint: "e.g., 3",
                            icon: Icons.group,
                            controller: _servingsController,
                          ),
                          const SizedBox(height: 20),
                          _buildInputField(
                            label: "Weekly Budget (VNĐ)",
                            hint: "e.g., 2000000",
                            icon: Icons.wallet,
                            controller: _budgetController,
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            child: NeuButton(
                              onTap: _isGeneratingMenu
                                  ? () {}
                                  : _generateFamilyMenu,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: _isGeneratingMenu
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                          color: AppColors.primary,
                                          strokeWidth: 2))
                                  : Text(
                                      _weeklyMenu.isEmpty
                                          ? "Generate Menu"
                                          : "Regenerate Menu",
                                      style: const TextStyle(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),
                    if (_weeklyMenu.isNotEmpty) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("7-Day Menu",
                              style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20)),
                          GestureDetector(
                            onTap: _resetMenu,
                            child: const Text("Clear",
                                style: TextStyle(
                                    color: AppColors.textTertiary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildWeeklyMenu(),
                    ],
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          NeuIconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
            onTap: () => Navigator.pop(context),
            width: 44,
            height: 44,
          ),
          const Expanded(
            child: Text(
              'Family Budget',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary),
            ),
          ),
          NeuIconButton(
            icon: const Icon(Icons.more_vert, color: AppColors.textPrimary),
            onTap: _openSavedFamilyMeals,
            width: 44,
            height: 44,
          ),
        ],
      ),
    );
  }

  Widget _buildRecentGroceries() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Recent Groceries',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary)),
            TextButton(
              onPressed: _openGroceryList,
              child: const Text('View All',
                  style: TextStyle(
                      color: AppColors.primary, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _buildGroceryTripCard(
          'Weekly Shopping List',
          'Live ingredients grouped from your meal history',
          'Open List',
          'Structured',
          Icons.shopping_basket,
          onTap: _openGroceryList,
        ),
        _buildGroceryTripCard(
          'Saved Family Plans',
          'Review saved menus and inspect ingredient costs',
          'View Plans',
          'Family',
          Icons.inventory_2_outlined,
          onTap: _openSavedFamilyMeals,
        ),
      ],
    );
  }

  Widget _buildGroceryTripCard(String storeName, String details, String cost,
      String category, IconData icon,
      {required VoidCallback onTap}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: NeuCard(
        onTap: onTap,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: AppColors.primary),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(storeName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                                fontSize: 15)),
                        const SizedBox(height: 4),
                        Text(details,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.textSecondary, fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(cost,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        fontSize: 15)),
                const SizedBox(height: 4),
                Text(category,
                    style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputField(
      {required String label,
      required String hint,
      required IconData icon,
      required TextEditingController controller}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        NeuInput(
          hintText: hint,
          prefixIcon: icon,
          controller: controller,
          keyboardType: TextInputType.number,
        ),
      ],
    );
  }

  Widget _buildDonutChart() {
    double totalSpent = 0;
    for (var dayData in _weeklyMenu.values) {
      totalSpent += (dayData["totalCost"] ?? 0);
    }

    double budget = double.tryParse(_budgetController.text
            .trim()
            .replaceAll(".", "")
            .replaceAll(",", "")) ??
        2000000;
    if (budget <= 0) budget = totalSpent > 0 ? totalSpent : 1;

    double ratio = totalSpent / budget;
    if (ratio > 1.0) ratio = 1.0;
    int percent = (ratio * 100).toInt();

    return NeuCard(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          SizedBox(
            width: 192,
            height: 192,
            child: Stack(
              children: [
                Center(
                  child: SizedBox(
                    width: 160,
                    height: 160,
                    child: CircularProgressIndicator(
                      value: 1.0,
                      strokeWidth: 16,
                      color: AppColors.primaryLight.withValues(alpha: 0.2),
                    ),
                  ),
                ),
                Center(
                  child: SizedBox(
                    width: 160,
                    height: 160,
                    child: CircularProgressIndicator(
                      value: ratio,
                      strokeWidth: 16,
                      backgroundColor: Colors.transparent,
                      color: AppColors.primary,
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_formatPrice(totalSpent),
                          style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary)),
                      const SizedBox(height: 4),
                      Text('/ ${_formatPrice(budget)}',
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text('Budget Spent',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary)),
          Text('$percent% of weekly goal reached',
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primary)),
        ],
      ),
    );
  }

  Widget _buildWeeklyMenu() {
    return Column(
      children: _weekdaysVi.map((dayVi) {
        final dayData = _weeklyMenu[dayVi];
        if (dayData == null) return const SizedBox();

        final meals = dayData["meals"];
        final ingredientCount = dayData["ingredientCount"];
        final totalCost = dayData["totalCost"];

        String englishDay = dayVi;
        if (dayVi == "Thứ 2") englishDay = "Monday";
        if (dayVi == "Thứ 3") englishDay = "Tuesday";
        if (dayVi == "Thứ 4") englishDay = "Wednesday";
        if (dayVi == "Thứ 5") englishDay = "Thursday";
        if (dayVi == "Thứ 6") englishDay = "Friday";
        if (dayVi == "Thứ 7") englishDay = "Saturday";
        if (dayVi == "Chủ nhật") englishDay = "Sunday";

        return Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: NeuCard(
            padding: EdgeInsets.zero,
            child: ExpansionTile(
              tilePadding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              shape: const Border(),
              iconColor: AppColors.primary,
              collapsedIconColor: AppColors.textSecondary,
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(englishDay,
                      style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 16)),
                  GestureDetector(
                    onTap: () => _toggleSaveDay(dayVi, dayData),
                    child: Icon(
                      _savedDays.contains(dayVi)
                          ? Icons.favorite
                          : Icons.favorite_border,
                      color: _savedDays.contains(dayVi)
                          ? Colors.redAccent
                          : AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
              subtitle: Text("$ingredientCount ingredients",
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 13)),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _formatPriceFull(totalCost),
                    style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 14),
                  ),
                  const Icon(Icons.expand_more,
                      color: AppColors.textSecondary, size: 20),
                ],
              ),
              children: [
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text("Daily Total: ${_formatPriceFull(totalCost)}",
                        style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 16),
                ..._buildMealGroups(meals),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  List<Widget> _buildMealGroups(List<dynamic> meals) {
    final Map<String, List<Map<String, dynamic>>> byMealType = {
      'Bữa sáng': [],
      'Bữa trưa': [],
      'Bữa chiều': [],
      'Bữa tối': [],
    };

    for (final item in meals) {
      final mealTypeVi =
          item['mealTypeVi'] ?? item['mealType'] ?? 'Bữa không rõ';
      final dish = item['dish'] ?? {};
      byMealType.putIfAbsent(mealTypeVi, () => []);
      byMealType[mealTypeVi]!.add(dish);
    }

    final List<Widget> widgets = [];

    byMealType.forEach((mealNameVi, dishes) {
      if (dishes.isEmpty) return;

      String mealNameEn = mealNameVi;
      if (mealNameVi == 'Bữa sáng') mealNameEn = 'Breakfast';
      if (mealNameVi == 'Bữa trưa') mealNameEn = 'Lunch';
      if (mealNameVi == 'Bữa chiều') mealNameEn = 'Lunch';
      if (mealNameVi == 'Bữa tối') mealNameEn = 'Dinner';

      widgets.add(Padding(
        padding: const EdgeInsets.only(bottom: 12, left: 20, right: 20),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(mealNameEn,
              style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16)),
        ),
      ));

      for (final dish in dishes) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12.0, left: 20, right: 20),
            child: InkWell(
              onTap: () => _showMealDetail(dish),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.backgroundLight,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(dish['name'] ?? 'Meal',
                              style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15)),
                          const SizedBox(height: 6),
                          Row(children: [
                            const Icon(Icons.local_fire_department,
                                size: 14, color: Colors.orange),
                            const SizedBox(width: 4),
                            Text("${dish['calories'] ?? '---'} kcal",
                                style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500)),
                          ]),
                          const SizedBox(height: 6),
                          if (dish['pricePerPerson'] != null)
                            Text(
                              'Cost per person: ${_formatPriceFull(dish['pricePerPerson'])}',
                              style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold),
                            ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right,
                        color: AppColors.textTertiary),
                  ],
                ),
              ),
            ),
          ),
        );
      }
      widgets.add(const SizedBox(height: 8));
    });

    return widgets;
  }
}
