// lib/screens/home/personal_screen.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../core/navigation/app_navigation.dart';
import '../../core/network/api_client.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/dashboard_service.dart';
import '../../core/services/profile_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/neu_components.dart';
import '../auth/login_screen.dart';

class PersonalScreen extends StatefulWidget {
  const PersonalScreen({
    super.key,
    this.clearSessionOverride,
    this.loginBuilder,
    this.dashboardOverride,
  });

  final Future<void> Function()? clearSessionOverride;
  final Widget Function()? loginBuilder;
  final Future<Map<String, dynamic>?> Function()? dashboardOverride;

  @override
  State<PersonalScreen> createState() => _PersonalScreenState();
}

class _PersonalScreenState extends State<PersonalScreen> {
  final _formKey = GlobalKey<FormState>();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _basicInfoSectionKey = GlobalKey();
  final GlobalKey _preferencesSectionKey = GlobalKey();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _diseaseController = TextEditingController();
  final TextEditingController _familySizeController = TextEditingController();
  final TextEditingController _weeklyBudgetController = TextEditingController();

  final TextEditingController _dislikedMealsController =
      TextEditingController();
  final TextEditingController _dislikedGroupsController =
      TextEditingController();
  final TextEditingController _dislikedIngredientsController =
      TextEditingController();
  final TextEditingController _dislikedBreakfastGroupsController =
      TextEditingController();

  // Biến lưu trữ thông tin
  String _savedName = '';
  String _savedDisease = '';
  double? _savedWeight;
  double? _savedHeight;
  String _savedActivityLevel = '';
  String _savedGoal = '';
  String _savedFreeTime = '';
  int? _savedFamilySize;
  double? _savedWeeklyBudget;
  String _savedRole = 'user';

  List<Map<String, dynamic>> _recentMeals = [];
  bool _isLoadingMeals = true;
  bool _isLoadingDashboard = true;
  Map<String, dynamic>? _dashboardData;

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
    _fetchRecentMeals();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    if (mounted) {
      setState(() {
        _isLoadingDashboard = true;
      });
    }

    final data = await (widget.dashboardOverride?.call() ??
        DashboardService.fetchDashboard());

    if (!mounted) return;
    setState(() {
      _dashboardData = data?['dashboard'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(data!['dashboard'])
          : data;
      _isLoadingDashboard = false;
    });
  }

  Future<void> _loadUserInfo() async {
    await ProfileService.syncProfileToLocal();
    await ProfileService.syncPreferencesToLocal();
    SharedPreferences prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _savedName = prefs.getString('name') ?? '';
        _savedDisease = prefs.getString('disease') ?? '';
        _savedWeight = prefs.getDouble('weight');
        _savedHeight = prefs.getDouble('height');
        _savedActivityLevel = prefs.getString('activity_level') ?? '';
        _savedGoal = prefs.getString('goal') ?? '';
        _savedFreeTime = prefs.getString('free_time') ?? '';
        _savedFamilySize = prefs.getInt('family_size');
        _savedWeeklyBudget = prefs.getDouble('weekly_budget');
        _savedRole = prefs.getString('userRole') ?? 'user';

        _nameController.text = _savedName;
        _diseaseController.text = _savedDisease;
        _familySizeController.text =
            _savedFamilySize == null ? '' : _savedFamilySize.toString();
        _weeklyBudgetController.text = _savedWeeklyBudget == null
            ? ''
            : _savedWeeklyBudget!.toStringAsFixed(0);

        final dislikedMeals = prefs.getStringList('dislikedMeals') ?? [];
        final dislikedGroups = prefs.getStringList('dislikedGroups') ?? [];
        final dislikedIngredients =
            prefs.getStringList('dislikedIngredients') ?? [];
        final dislikedBreakfastGroups =
            prefs.getStringList('dislikedBreakfastGroups') ?? [];

        _dislikedMealsController.text = dislikedMeals.join(', ');
        _dislikedGroupsController.text = dislikedGroups.join(', ');
        _dislikedIngredientsController.text = dislikedIngredients.join(', ');
        _dislikedBreakfastGroupsController.text =
            dislikedBreakfastGroups.join(', ');
      });
    }
  }

  Future<void> _savePersonalInfo() async {
    if (_formKey.currentState?.validate() ?? false) {
      FocusScope.of(context).unfocus();
      final name = _nameController.text.trim();
      final disease = _diseaseController.text.trim();

      final success = await ProfileService.updateProfile({
        'name': name,
        'disease': disease,
      });

      if (!success) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không thể lưu thông tin cá nhân lên server.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (mounted) {
        setState(() {
          _savedName = name;
          _savedDisease = disease;
        });
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Thông tin cá nhân đã được lưu!'),
          backgroundColor: AppColors.primary,
        ),
      );
    }
  }

  Future<void> _saveDislikes() async {
    FocusScope.of(context).unfocus();

    List<String> toList(String text) => text
        .split(',')
        .map((s) => s.trim().toLowerCase())
        .where((s) => s.isNotEmpty)
        .toList();

    final newDislikedMeals = toList(_dislikedMealsController.text);
    final newDislikedGroups = toList(_dislikedGroupsController.text);
    final newDislikedIngredients = toList(_dislikedIngredientsController.text);
    final newDislikedBreakfastGroups =
        toList(_dislikedBreakfastGroupsController.text);

    final success = await ProfileService.updateProfile({
      'dislikes': {
        'dislikedMeals': newDislikedMeals,
        'dislikedGroups': newDislikedGroups,
        'dislikedIngredients': newDislikedIngredients,
        'dislikedBreakfastGroups': newDislikedBreakfastGroups,
      },
    });

    if (!success) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không thể lưu sở thích và dị ứng lên server.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (mounted) {
      setState(() {
        _dislikedMealsController.text = newDislikedMeals.join(', ');
        _dislikedGroupsController.text = newDislikedGroups.join(', ');
        _dislikedIngredientsController.text = newDislikedIngredients.join(', ');
        _dislikedBreakfastGroupsController.text =
            newDislikedBreakfastGroups.join(', ');
      });
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('✅ Sở thích và Dị ứng đã được lưu!'),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  Future<void> _fetchRecentMeals() async {
    setState(() {
      _isLoadingMeals = true;
    });

    List<Map<String, dynamic>> allMeals = [];

    try {
      final response = await ApiClient.get(
        '/meal-history/me',
        authenticated: true,
      );

      if (response.statusCode == 200) {
        final histories =
            List<Map<String, dynamic>>.from(json.decode(response.body));

        for (final history in histories) {
          final groupedMeals = _buildGroupedMealsFromServer(history['meals']);
          final datetime = history['dateAdded']?.toString() ??
              DateTime.now().toIso8601String();

          allMeals.addAll(
            groupedMeals
                .map(
                  (mealGroup) => {
                    'meal': mealGroup['meal'],
                    'details': mealGroup['details'],
                    'datetime': datetime,
                  },
                )
                .cast<Map<String, dynamic>>(),
          );
        }
      }
    } catch (e) {
      // Ignore and show empty state.
    }

    allMeals.sort((a, b) {
      try {
        return DateTime.parse(b['datetime'])
            .compareTo(DateTime.parse(a['datetime']));
      } catch (e) {
        return 0;
      }
    });

    if (mounted) {
      setState(() {
        _recentMeals = allMeals.take(5).toList();
        _isLoadingMeals = false;
      });
    }
  }

  Future<void> _savePreferences() async {
    FocusScope.of(context).unfocus();

    final familySize = int.tryParse(_familySizeController.text.trim());
    final weeklyBudget = double.tryParse(_weeklyBudgetController.text.trim());

    final success = await ProfileService.updatePreferences({
      'goal': _savedGoal,
      'activityLevel': _savedActivityLevel,
      'freeTime': _savedFreeTime,
      'familySize': familySize,
      'weeklyBudget': weeklyBudget,
    });

    if (!success) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không thể lưu household preferences lên server.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (!mounted) return;
    await _loadUserInfo();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('✅ Household preferences đã được lưu!'),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  void _scrollToSection(GlobalKey key) {
    final context = key.currentContext;
    if (context == null) return;

    Scrollable.ensureVisible(
      context,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      alignment: 0.1,
    );
  }

  Future<void> _openMealManagement() async {
    await AppNavigation.pushMealManagement(context);
  }

  Future<void> _openAdminDashboard() async {
    await AppNavigation.pushAdminDashboard(context);
  }

  Future<void> _openIngredientManagement() async {
    await AppNavigation.pushIngredientManagement(context);
  }

  Future<void> _openReminderSettings() async {
    await AppNavigation.pushReminderSettings(context);
  }

  bool get _isAdmin => _savedRole == 'admin';

  String _formatGoalLabel(String value) {
    switch (value) {
      case 'lose':
        return 'Lose Weight';
      case 'gain':
        return 'Gain Muscle';
      case 'maintain':
        return 'Maintain';
      default:
        return 'Not set';
    }
  }

  String _formatFreeTimeLabel(String value) {
    switch (value) {
      case 'under_30':
        return 'Under 30 mins';
      case '30_to_60':
        return '30 - 60 mins';
      case 'over_60':
        return 'Over 60 mins';
      default:
        return 'Not set';
    }
  }

  Future<void> _logout() async {
    await (widget.clearSessionOverride?.call() ?? AuthService.logout());
    if (!mounted) return;

    AppNavigation.goToLogin(
      context,
      fallbackBuilder: (_) =>
          widget.loginBuilder?.call() ?? const LoginScreen(),
    );
  }

  List<Map<String, dynamic>> _buildGroupedMealsFromServer(dynamic meals) {
    if (meals is! List) {
      return const [];
    }

    final groupedMeals = <String, List<Map<String, dynamic>>>{
      'Bữa sáng': [],
      'Bữa trưa': [],
      'Bữa tối': [],
    };

    for (final item in meals) {
      if (item is! Map) continue;

      final mealType = _toMealTypeLabel(item['mealType']?.toString());
      final mealId = item['mealId'];
      final normalizedDish = <String, dynamic>{
        '_id': mealId is Map ? mealId['_id'] : mealId,
        'name': item['mealName'],
        'ingredients': item['ingredients'] ?? [],
        'calories': item['calories'] ?? 0,
        'protein': item['protein'] ?? 0,
        'fat': item['fat'] ?? 0,
        'carbs': item['carbs'] ?? 0,
        'image_url': item['image_url'],
      };

      groupedMeals.putIfAbsent(mealType, () => []).add(normalizedDish);
    }

    return groupedMeals.entries
        .where((entry) => entry.value.isNotEmpty)
        .map(
          (entry) => {
            'meal': entry.key,
            'details': entry.value,
          },
        )
        .toList();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Profile',
          style: TextStyle(
              color: AppColors.textPrimary, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (_isAdmin)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings_outlined,
                  color: AppColors.textSecondary),
              tooltip: 'Admin CMS',
              onPressed: _openAdminDashboard,
            ),
          IconButton(
            icon: const Icon(Icons.logout_rounded,
                color: AppColors.textSecondary),
            tooltip: 'Log Out',
            onPressed: _logout,
          ),
        ],
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          await _loadUserInfo();
          await _fetchRecentMeals();
          await _loadDashboard();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          controller: _scrollController,
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildUserCard(),
              const SizedBox(height: 16),
              _buildStatsCard(),
              const SizedBox(height: 16),
              _buildDashboardCard(),
              const SizedBox(height: 16),
              const Text('SYSTEM PREFERENCES',
                  style: TextStyle(
                      color: AppColors.textTertiary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5)),
              const SizedBox(height: 16),
              KeyedSubtree(
                key: _basicInfoSectionKey,
                child: _buildPersonalInfoForm(),
              ),
              const SizedBox(height: 16),
              _buildDislikesSection(),
              const SizedBox(height: 16),
              KeyedSubtree(
                key: _preferencesSectionKey,
                child: _buildHouseholdPreferencesSection(),
              ),
              const SizedBox(height: 24),
              Text(_isAdmin ? 'ADMIN' : 'TOOLS',
                  style: const TextStyle(
                      color: AppColors.textTertiary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5)),
              const SizedBox(height: 16),
              _buildManagementToolsSection(),
              const SizedBox(height: 24),
              const Text('ACTIVITY LOG',
                  style: TextStyle(
                      color: AppColors.textTertiary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5)),
              const SizedBox(height: 16),
              _buildRecentMealsSection(),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUserCard() {
    return NeuCard(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          SizedBox(
            width: 96,
            height: 96,
            child: Stack(
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.white, width: 4),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 4)),
                    ],
                  ),
                  child: const Icon(Icons.person,
                      size: 48, color: AppColors.primary),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 4),
                      ],
                    ),
                    child:
                        const Icon(Icons.edit, size: 14, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(_savedName.isEmpty ? 'Alex Green' : _savedName,
              style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 4),
          const Text('Healthy Eating Enthusiast',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: _isAdmin
                  ? Colors.orange.withValues(alpha: 0.12)
                  : AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              _isAdmin ? 'ADMIN' : 'USER',
              style: TextStyle(
                color: _isAdmin ? Colors.deepOrange : AppColors.primaryDark,
                fontWeight: FontWeight.bold,
                fontSize: 12,
                letterSpacing: 1,
              ),
            ),
          ),
          const SizedBox(height: 20),
          NeuButton(
            onTap: () => _scrollToSection(_basicInfoSectionKey),
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
            child: const Text('Edit Profile',
                style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 14)),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsCard() {
    return NeuCard(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                    child: _buildStatItem(
                        Icons.monitor_weight_outlined,
                        'Weight',
                        '${_savedWeight?.toStringAsFixed(1) ?? '---'} kg')),
                Container(
                    width: 1, height: 40, color: AppColors.backgroundLight),
                Expanded(
                    child: _buildStatItem(Icons.height, 'Height',
                        '${_savedHeight?.toStringAsFixed(0) ?? '---'} cm')),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(color: AppColors.backgroundLight),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                    child: _buildStatItem(
                        Icons.directions_run,
                        'Activity',
                        _savedActivityLevel == 'frequent'
                            ? 'Frequent'
                            : _savedActivityLevel == 'infrequent'
                                ? 'Rare'
                                : 'Unknown')),
                Container(
                    width: 1, height: 40, color: AppColors.backgroundLight),
                Expanded(
                    child: _buildStatItem(
                        Icons.medical_services_outlined,
                        'Condition',
                        _savedDisease.isEmpty ? 'None' : _savedDisease)),
              ],
            ),
          ],
        ));
  }

  Widget _buildDashboardCard() {
    if (_isLoadingDashboard) {
      return const NeuCard(
        child: SizedBox(
          height: 140,
          child: Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
        ),
      );
    }

    final summary =
        Map<String, dynamic>.from(_dashboardData?['summary'] ?? const {});
    final favoriteMeals = List<Map<String, dynamic>>.from(
        _dashboardData?['favoriteMeals'] ?? const []);

    final bmiValue = summary['bmi']?.toString() ?? '--';
    final bmiCategory = summary['bmiCategory']?.toString() ?? 'unknown';
    final plannedDays = summary['plannedDaysCount']?.toString() ?? '0';
    final weeklyCalories = summary['totalCaloriesThisWeek']?.toString() ?? '0';
    final favoritesCount = summary['favoriteMealsCount']?.toString() ?? '0';
    final groceryItems = summary['groceryItemsCount']?.toString() ?? '0';
    final mealStreak = summary['mealPlanStreak']?.toString() ?? '0';
    final likedMeals = summary['likedMealsCount']?.toString() ?? '0';

    return NeuCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'DASHBOARD INSIGHTS',
            style: TextStyle(
              color: AppColors.textTertiary,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                  child: _buildInsightTile('BMI', '$bmiValue • $bmiCategory')),
              const SizedBox(width: 12),
              Expanded(child: _buildInsightTile('Planned Days', plannedDays)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _buildInsightTile('Weekly kcal', weeklyCalories)),
              const SizedBox(width: 12),
              Expanded(child: _buildInsightTile('Meal Streak', mealStreak)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _buildInsightTile('Favorites', favoritesCount)),
              const SizedBox(width: 12),
              Expanded(child: _buildInsightTile('Likes', likedMeals)),
              const SizedBox(width: 12),
              Expanded(child: _buildInsightTile('Grocery Items', groceryItems)),
            ],
          ),
          if (favoriteMeals.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Text(
              'Favorite Meals',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: favoriteMeals
                  .map(
                    (meal) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        meal['name']?.toString() ?? 'Meal',
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInsightTile(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textTertiary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, color: AppColors.primary, size: 24),
        const SizedBox(height: 8),
        Text(value,
            style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.bold),
            textAlign: TextAlign.center),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(
                color: AppColors.textTertiary,
                fontSize: 10,
                letterSpacing: 1.0),
            textAlign: TextAlign.center),
      ],
    );
  }

  Widget _buildPersonalInfoForm() {
    return NeuCard(
        padding: EdgeInsets.zero,
        child: ExpansionTile(
            tilePadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            iconColor: AppColors.primary,
            collapsedIconColor: AppColors.textSecondary,
            shape: const Border(),
            title: const Text('Edit Basic Info',
                style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.backgroundLight),
                        ),
                        child: TextFormField(
                          controller: _nameController,
                          style: const TextStyle(color: AppColors.textPrimary),
                          decoration: const InputDecoration(
                            labelText: 'Full Name',
                            prefixIcon: Icon(Icons.person_outline,
                                color: AppColors.primary),
                            labelStyle:
                                TextStyle(color: AppColors.textSecondary),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                          ),
                          validator: (value) => value == null || value.isEmpty
                              ? 'Please enter your name'
                              : null,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.backgroundLight),
                        ),
                        child: TextFormField(
                          controller: _diseaseController,
                          style: const TextStyle(color: AppColors.textPrimary),
                          decoration: const InputDecoration(
                            labelText: 'Underlying Condition (if any)',
                            prefixIcon: Icon(Icons.medical_services_outlined,
                                color: AppColors.primary),
                            labelStyle:
                                TextStyle(color: AppColors.textSecondary),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: NeuButton(
                          onTap: _savePersonalInfo,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: const Text('Save Information',
                              style: TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16)),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            ]));
  }

  Widget _buildDislikesSection() {
    return NeuCard(
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        iconColor: AppColors.primary,
        collapsedIconColor: AppColors.textSecondary,
        shape: const Border(),
        title: const Text('Preferences & Allergies',
            style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.bold)),
        subtitle: const Text('Set foods to avoid',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _buildDislikeField(_dislikedMealsController, 'Specific Meals',
                    'e.g., Lemon Garlic Chicken', Icons.restaurant),
                const SizedBox(height: 16),
                _buildDislikeField(_dislikedGroupsController, 'Food Groups',
                    'e.g., Beef, Fish', Icons.category),
                const SizedBox(height: 16),
                _buildDislikeField(_dislikedIngredientsController,
                    'Ingredients', 'e.g., Garlic, Peanuts', Icons.grass),
                const SizedBox(height: 16),
                _buildDislikeField(
                    _dislikedBreakfastGroupsController,
                    'Breakfast Items',
                    'e.g., Chicken, Rice',
                    Icons.free_breakfast),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: NeuButton(
                    onTap: _saveDislikes,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: const Text('Save Settings',
                        style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHouseholdPreferencesSection() {
    return NeuCard(
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        initiallyExpanded: true,
        tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        iconColor: AppColors.primary,
        collapsedIconColor: AppColors.textSecondary,
        shape: const Border(),
        title: const Text(
          'Household Preferences',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          '${_formatGoalLabel(_savedGoal)} • ${_savedFamilySize ?? '-'} people • ${_formatFreeTimeLabel(_savedFreeTime)}',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildPreferenceLabel('Goal'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _buildPreferenceChoice(
                      label: 'Lose',
                      selected: _savedGoal == 'lose',
                      onTap: () => setState(() => _savedGoal = 'lose'),
                    ),
                    _buildPreferenceChoice(
                      label: 'Maintain',
                      selected: _savedGoal == 'maintain',
                      onTap: () => setState(() => _savedGoal = 'maintain'),
                    ),
                    _buildPreferenceChoice(
                      label: 'Gain',
                      selected: _savedGoal == 'gain',
                      onTap: () => setState(() => _savedGoal = 'gain'),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _buildPreferenceLabel('Activity Level'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _buildPreferenceChoice(
                      label: 'Frequent',
                      selected: _savedActivityLevel == 'frequent',
                      onTap: () =>
                          setState(() => _savedActivityLevel = 'frequent'),
                    ),
                    _buildPreferenceChoice(
                      label: 'Rare',
                      selected: _savedActivityLevel == 'infrequent',
                      onTap: () =>
                          setState(() => _savedActivityLevel = 'infrequent'),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _buildPreferenceLabel('Free Time'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _buildPreferenceChoice(
                      label: 'Under 30m',
                      selected: _savedFreeTime == 'under_30',
                      onTap: () => setState(() => _savedFreeTime = 'under_30'),
                    ),
                    _buildPreferenceChoice(
                      label: '30-60m',
                      selected: _savedFreeTime == '30_to_60',
                      onTap: () => setState(() => _savedFreeTime = '30_to_60'),
                    ),
                    _buildPreferenceChoice(
                      label: '60m+',
                      selected: _savedFreeTime == 'over_60',
                      onTap: () => setState(() => _savedFreeTime = 'over_60'),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _buildPreferenceInput(
                        controller: _familySizeController,
                        label: 'Family Size',
                        hint: '4',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildPreferenceInput(
                        controller: _weeklyBudgetController,
                        label: 'Weekly Budget',
                        hint: '1500000',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: NeuButton(
                    onTap: _savePreferences,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: const Text(
                      'Save Household Preferences',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildManagementToolsSection() {
    return Column(
      children: [
        _buildManagementCard(
          icon: Icons.notifications_active_outlined,
          title: 'Reminder Settings',
          description: 'Configure meal, workout, and hydration reminders.',
          onTap: _openReminderSettings,
        ),
        if (_isAdmin) ...[
          const SizedBox(height: 12),
          _buildManagementCard(
            icon: Icons.admin_panel_settings_outlined,
            title: 'Admin CMS',
            description:
                'Open the control center for docs, tools, and admin shortcuts.',
            onTap: _openAdminDashboard,
          ),
          const SizedBox(height: 12),
          _buildManagementCard(
            icon: Icons.restaurant_menu,
            title: 'Meal Management',
            description:
                'Create, edit, search, and delete meals from the backend.',
            onTap: _openMealManagement,
          ),
          const SizedBox(height: 12),
          _buildManagementCard(
            icon: Icons.inventory_2_outlined,
            title: 'Ingredient Management',
            description:
                'Manage ingredient pricing, aliases, units, and categories.',
            onTap: _openIngredientManagement,
          ),
        ],
      ],
    );
  }

  Widget _buildManagementCard({
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
  }) {
    return NeuCard(
      onTap: onTap,
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              icon,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.arrow_forward_ios_rounded,
            color: AppColors.textTertiary,
            size: 18,
          ),
        ],
      ),
    );
  }

  Widget _buildPreferenceLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 14,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildPreferenceChoice({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.12)
              : AppColors.background,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.backgroundLight,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.primaryDark : AppColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildPreferenceInput({
    required TextEditingController controller,
    required String label,
    required String hint,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.backgroundLight),
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: TextInputType.number,
        style: const TextStyle(color: AppColors.textPrimary),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle: const TextStyle(color: AppColors.textSecondary),
          hintStyle: const TextStyle(color: AppColors.textTertiary),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }

  Widget _buildDislikeField(TextEditingController controller, String label,
      String hint, IconData icon) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.backgroundLight),
      ),
      child: TextFormField(
        controller: controller,
        style: const TextStyle(color: AppColors.textPrimary),
        maxLines: 2,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon, color: Colors.red[400]),
          labelStyle: const TextStyle(color: AppColors.textSecondary),
          hintStyle:
              TextStyle(color: AppColors.textSecondary.withValues(alpha: 0.5)),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }

  Widget _buildRecentMealsSection() {
    return _isLoadingMeals
        ? const Center(
            child: CircularProgressIndicator(color: AppColors.primary))
        : _recentMeals.isEmpty
            ? NeuCard(
                padding: const EdgeInsets.all(40),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.restaurant_menu,
                          size: 48,
                          color: AppColors.textTertiary.withValues(alpha: 0.5)),
                      const SizedBox(height: 12),
                      const Text('No meal log available',
                          style: TextStyle(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              )
            : ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _recentMeals.length,
                itemBuilder: (context, index) {
                  final meal = _recentMeals[index];
                  final mealName = meal['meal'] ?? 'Unnamed Meal';
                  final details = (meal['details'] as List?) ?? [];

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: NeuCard(
                      padding: EdgeInsets.zero,
                      child: ExpansionTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8)),
                          child: const Icon(Icons.restaurant,
                              color: AppColors.primary, size: 20),
                        ),
                        title: Text(mealName,
                            style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.bold,
                                fontSize: 15)),
                        subtitle: Text('${details.length} dish(es)',
                            style: const TextStyle(
                                color: AppColors.textSecondary, fontSize: 12)),
                        iconColor: AppColors.primary,
                        collapsedIconColor: AppColors.textSecondary,
                        shape: const Border(),
                        children: details.map<Widget>((dish) {
                          return Container(
                            decoration: const BoxDecoration(
                              border: Border(
                                  top: BorderSide(
                                      color: AppColors.backgroundLight)),
                            ),
                            child: ListTile(
                              dense: true,
                              contentPadding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              leading: const Icon(Icons.circle,
                                  size: 8, color: AppColors.primary),
                              title: Text(dish['name'] ?? 'Unnamed Dish',
                                  style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 14)),
                              trailing: Text(
                                  '${dish['calories'] ?? '---'} kcal',
                                  style: const TextStyle(
                                      color: AppColors.primary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold)),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  );
                },
              );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _nameController.dispose();
    _diseaseController.dispose();
    _familySizeController.dispose();
    _weeklyBudgetController.dispose();
    _dislikedMealsController.dispose();
    _dislikedGroupsController.dispose();
    _dislikedIngredientsController.dispose();
    _dislikedBreakfastGroupsController.dispose();
    super.dispose();
  }
}
