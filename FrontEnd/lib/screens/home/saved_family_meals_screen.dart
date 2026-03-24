import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/api_client.dart';
import '../../theme/app_colors.dart';
import '../../widgets/neu_components.dart';

class SavedFamilyMealsScreen extends StatefulWidget {
  const SavedFamilyMealsScreen({
    super.key,
    this.autoLoadOnInit = true,
    this.preferencesOverride,
    this.mealDetailRequest,
    this.initialSavedDayDetails,
  });

  final bool autoLoadOnInit;
  final Future<SharedPreferences> Function()? preferencesOverride;
  final Future<http.Response> Function(String mealId)? mealDetailRequest;
  final List<Map<String, dynamic>>? initialSavedDayDetails;

  @override
  State<SavedFamilyMealsScreen> createState() => _SavedFamilyMealsScreenState();
}

class _SavedFamilyMealsScreenState extends State<SavedFamilyMealsScreen> {
  List<Map<String, dynamic>> _savedDays = [];
  final Set<String> _expandedDays = <String>{};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _savedDays = widget.initialSavedDayDetails != null
        ? List<Map<String, dynamic>>.from(widget.initialSavedDayDetails!)
        : [];
    _isLoading = widget.autoLoadOnInit && widget.initialSavedDayDetails == null;

    if (widget.autoLoadOnInit && widget.initialSavedDayDetails == null) {
      _loadSavedDays();
    }
  }

  Future<SharedPreferences> _getPrefs() {
    return widget.preferencesOverride?.call() ??
        SharedPreferences.getInstance();
  }

  Future<void> _loadSavedDays() async {
    final prefs = await _getPrefs();
    final json = prefs.getString('saved_family_days_detail');

    if (!mounted) return;

    setState(() {
      _savedDays =
          json != null ? List<Map<String, dynamic>>.from(jsonDecode(json)) : [];
      _isLoading = false;
    });
  }

  Future<void> _removeDay(String day) async {
    final prefs = await _getPrefs();

    setState(() {
      _savedDays.removeWhere((item) => item['day'] == day);
      _expandedDays.remove(day);
    });

    final savedDays = prefs.getStringList('saved_family_days') ?? [];
    savedDays.remove(day);

    await prefs.setStringList('saved_family_days', savedDays);
    await prefs.setString('saved_family_days_detail', jsonEncode(_savedDays));

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Removed saved plan for $day'),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  String _formatPrice(num value) {
    final s = value.toStringAsFixed(0);
    final regex = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return '${s.replaceAllMapped(regex, (m) => '${m[1]}.')}đ';
  }

  Future<void> _showMealDetail(Map<String, dynamic> dish) async {
    final mealId = dish['mealId'] ?? dish['_id'];
    if (mealId == null) return;

    try {
      final res = await (widget.mealDetailRequest?.call(mealId.toString()) ??
          ApiClient.get('/meals/$mealId/ingredient-costs'));

      if (res.statusCode != 200) {
        throw Exception('Không thể tải chi tiết món ăn');
      }

      final data = json.decode(res.body);
      final ingredients =
          List<Map<String, dynamic>>.from(data['ingredients'] ?? const []);
      final totalCost = data['totalCostPerPerson'] as num? ?? 0;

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
            initialChildSize: 0.72,
            builder: (_, controller) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dish['name']?.toString() ?? 'Meal Detail',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Total cost: ${_formatPrice(totalCost)}',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Ingredients:',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView.builder(
                        controller: controller,
                        itemCount: ingredients.length,
                        itemBuilder: (_, index) {
                          final ingredient = ingredients[index];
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
                                  child: Text(
                                    ingredient['original']?.toString() ?? '-',
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                Text(
                                  _formatPrice(
                                      (ingredient['price'] as num?) ?? 0),
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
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

  List<Widget> _buildMealGroups(List<dynamic> meals) {
    final grouped = <String, List<Map<String, dynamic>>>{};

    for (final item in meals) {
      final mealTypeVi = item['mealTypeVi']?.toString() ??
          item['mealType']?.toString() ??
          'Khác';
      final dish = Map<String, dynamic>.from(item['dish'] ?? item);
      grouped.putIfAbsent(mealTypeVi, () => []).add(dish);
    }

    final widgets = <Widget>[];

    for (final entry in grouped.entries) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            entry.key,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),
      );

      for (final dish in entry.value) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: () => _showMealDetail(dish),
              child: Container(
                padding: const EdgeInsets.all(14),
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
                          Text(
                            dish['name']?.toString() ?? 'Meal',
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${dish['calories'] ?? '---'} kcal',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                          if (dish['pricePerPerson'] != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Cost per person: ${_formatPrice((dish['pricePerPerson'] as num?) ?? 0)}',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right,
                      color: AppColors.textTertiary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }
    }

    return widgets;
  }

  Widget _buildPlanCard(Map<String, dynamic> item) {
    final day = item['day']?.toString() ?? 'Unknown';
    final data = Map<String, dynamic>.from(item['data'] ?? const {});
    final meals = List<dynamic>.from(data['meals'] ?? const []);
    final totalCost = (data['totalCost'] as num?) ?? 0;
    final ingredientCount = (data['ingredientCount'] as num?) ?? 0;
    final isExpanded = _expandedDays.contains(day);

    return NeuCard(
      key: ValueKey('saved-plan-card-$day'),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () {
                    setState(() {
                      if (isExpanded) {
                        _expandedDays.remove(day);
                      } else {
                        _expandedDays.add(day);
                      }
                    });
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          day,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '$ingredientCount ingredients • ${meals.length} meals',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _formatPrice(totalCost),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  IconButton(
                    key: ValueKey('delete-saved-plan-$day'),
                    tooltip: 'Delete saved plan',
                    onPressed: () => _removeDay(day),
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Colors.redAccent,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (isExpanded) ...[
            const SizedBox(height: 16),
            ..._buildMealGroups(meals),
          ],
        ],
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
        foregroundColor: AppColors.textPrimary,
        title: const Text(
          'Saved Family Plans',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : _savedDays.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 64,
                          color: AppColors.textTertiary.withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'You have not saved any family plans yet',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    itemCount: _savedDays.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 14),
                    itemBuilder: (context, index) =>
                        _buildPlanCard(_savedDays[index]),
                  ),
      ),
    );
  }
}
