import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/api_client.dart';
import '../../core/services/session_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/neu_components.dart';

class IngredientPriceScreen extends StatefulWidget {
  const IngredientPriceScreen({
    super.key,
    this.autoLoadOnInit = true,
    this.initialWeeklyData,
    this.fetchWeeklyIngredientsRequest,
    this.preferencesOverride,
  });

  final bool autoLoadOnInit;
  final Map<String, dynamic>? initialWeeklyData;
  final Future<http.Response> Function()? fetchWeeklyIngredientsRequest;
  final Future<SharedPreferences> Function()? preferencesOverride;

  @override
  State<IngredientPriceScreen> createState() => _IngredientPriceScreenState();
}

class _IngredientPriceScreenState extends State<IngredientPriceScreen> {
  Map<String, dynamic> _weeklyData = {};
  Map<String, bool> _checkedItems = {};
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _weeklyData = widget.initialWeeklyData != null
        ? Map<String, dynamic>.from(widget.initialWeeklyData!)
        : {};
    _isLoading = widget.autoLoadOnInit && widget.initialWeeklyData == null;

    if (widget.autoLoadOnInit && widget.initialWeeklyData == null) {
      _fetchWeeklyIngredients();
    } else {
      _restoreCheckedItems();
    }
  }

  Future<SharedPreferences> _getPrefs() {
    return widget.preferencesOverride?.call() ??
        SharedPreferences.getInstance();
  }

  Future<String> _getCheckedKey() async {
    final userId = await SessionService.getUserId() ?? 'guest';
    return 'grocery_checked_items_$userId';
  }

  Future<void> _restoreCheckedItems() async {
    final prefs = await _getPrefs();
    final key = await _getCheckedKey();
    final savedIds = prefs.getStringList(key) ?? const [];

    if (!mounted) return;

    setState(() {
      _checkedItems = {for (final id in savedIds) id: true};
    });
  }

  Future<void> _persistCheckedItems() async {
    final prefs = await _getPrefs();
    final key = await _getCheckedKey();
    final checkedIds = _checkedItems.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList();
    await prefs.setStringList(key, checkedIds);
  }

  Future<void> _fetchWeeklyIngredients() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await (widget.fetchWeeklyIngredientsRequest?.call() ??
          ApiClient.get('/ingredients/me/week', authenticated: true));

      if (response.statusCode != 200) {
        throw Exception('Khong the tai shopping list');
      }

      final data = Map<String, dynamic>.from(json.decode(response.body));
      await _restoreCheckedItems();

      if (!mounted) return;
      setState(() {
        _weeklyData = data;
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

  String _formatPrice(num value) {
    final s = value.toStringAsFixed(0);
    final regex = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return '${s.replaceAllMapped(regex, (m) => '${m[1]}.')}đ';
  }

  String _buildItemId(Map<String, dynamic> item) {
    final ingredientId = item['ingredientId']?.toString();
    final ingredientItem = item['ingredientItem'] as Map<String, dynamic>?;
    final unit =
        item['unit']?.toString() ?? ingredientItem?['unit']?.toString() ?? '';
    final fallbackName = ingredientItem?['name']?.toString() ??
        item['name']?.toString() ??
        'item';
    return ingredientId != null && ingredientId.isNotEmpty
        ? 'id:$ingredientId:$unit'
        : 'name:$fallbackName:$unit';
  }

  Future<void> _toggleItemCheck(String id) async {
    setState(() {
      _checkedItems[id] = !(_checkedItems[id] ?? false);
    });

    await _persistCheckedItems();
  }

  int _checkedCount(List<Map<String, dynamic>> items) {
    return items
        .where((item) => _checkedItems[_buildItemId(item)] == true)
        .length;
  }

  List<Map<String, dynamic>> get _weeklyIngredients =>
      List<Map<String, dynamic>>.from(_weeklyData['ingredients'] ?? const []);

  List<Map<String, dynamic>> get _days =>
      List<Map<String, dynamic>>.from(_weeklyData['days'] ?? const []);

  Widget _buildSummaryCard() {
    final items = _weeklyIngredients;
    final checkedCount = _checkedCount(items);
    final totalItems = items.length;
    final totalPrice = (_weeklyData['totalPrice'] as num?) ?? 0;
    final progress = totalItems == 0 ? 0.0 : checkedCount / totalItems;

    return NeuCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Text(
            'TOTAL ESTIMATED COST',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _formatPrice(totalPrice),
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w900,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 20),
          LinearProgressIndicator(
            value: progress,
            backgroundColor: AppColors.backgroundLight,
            color: AppColors.primary,
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
          ),
          const SizedBox(height: 12),
          Text(
            '$checkedCount of $totalItems items collected',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayChips() {
    if (_days.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: _days.map((day) {
        final dayLabel =
            day['dayLabel']?.toString() ?? day['day']?.toString() ?? '-';
        final totalPrice = (day['totalPrice'] as num?) ?? 0;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.cardLight,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.backgroundLight),
          ),
          child: Text(
            '$dayLabel • ${_formatPrice(totalPrice)}',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildIngredientItem(Map<String, dynamic> item) {
    final itemId = _buildItemId(item);
    final isChecked = _checkedItems[itemId] ?? false;
    final ingredientItem =
        Map<String, dynamic>.from(item['ingredientItem'] ?? const {});
    final displayName = item['name']?.toString() ??
        ingredientItem['displayText']?.toString() ??
        'Unknown';
    final quantity = (item['quantity'] as num?)?.toDouble();
    final unit =
        item['unit']?.toString() ?? ingredientItem['unit']?.toString() ?? '';
    final dayLabels = List<String>.from(item['dayLabels'] ?? const []);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: NeuCard(
        padding: const EdgeInsets.all(16),
        child: InkWell(
          onTap: () => _toggleItemCheck(itemId),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isChecked
                        ? AppColors.primary
                        : AppColors.textTertiary.withValues(alpha: 0.5),
                    width: 2,
                  ),
                  color: isChecked ? AppColors.primary : Colors.white,
                ),
                child: isChecked
                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: isChecked
                            ? AppColors.textSecondary
                            : AppColors.textPrimary,
                        decoration:
                            isChecked ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${quantity?.toStringAsFixed(quantity % 1 == 0 ? 0 : 1) ?? '-'} ${unit.isEmpty ? '' : unit}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (dayLabels.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: dayLabels
                            .map(
                              (day) => Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.primary.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  day,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.primaryDark,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                _formatPrice((item['price'] as num?) ?? 0),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: isChecked
                      ? AppColors.textSecondary
                      : AppColors.textPrimary,
                  decoration: isChecked ? TextDecoration.lineThrough : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGroceryList() {
    final ingredientsByCategory = <String, List<Map<String, dynamic>>>{};

    for (final item in _weeklyIngredients) {
      final category = item['category']?.toString() ?? 'Other';
      ingredientsByCategory.putIfAbsent(category, () => []).add(item);
    }

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSummaryCard(),
          const SizedBox(height: 20),
          _buildDayChips(),
          const SizedBox(height: 28),
          ...ingredientsByCategory.entries.map((entry) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 16),
                  child: Text(
                    entry.key.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textTertiary,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
                ...entry.value.map(_buildIngredientItem),
                const SizedBox(height: 12),
              ],
            );
          }),
          const SizedBox(height: 36),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.shopping_basket_outlined,
              size: 80,
              color: AppColors.textTertiary,
            ),
            const SizedBox(height: 16),
            const Text(
              'No grocery items found',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Add meals to your schedule to build a weekly shopping list.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 24),
            NeuButton(
              onTap: _fetchWeeklyIngredients,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: const Text(
                'Refresh',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 56, color: Colors.redAccent),
            const SizedBox(height: 16),
            Text(
              _errorMessage ?? 'Không thể tải shopping list',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              text: 'Retry',
              onTap: _fetchWeeklyIngredients,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(80),
        child: Container(
          padding:
              const EdgeInsets.only(left: 24, right: 24, top: 48, bottom: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              NeuIconButton(
                icon: const Icon(Icons.chevron_left,
                    color: AppColors.textPrimary, size: 28),
                onTap: () => Navigator.pop(context),
                width: 44,
                height: 44,
              ),
              const Text(
                'Shopping List',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
              NeuIconButton(
                icon: const Icon(Icons.refresh, color: AppColors.textPrimary),
                onTap: _fetchWeeklyIngredients,
                width: 44,
                height: 44,
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary))
            : _errorMessage != null
                ? _buildErrorState()
                : _weeklyIngredients.isEmpty
                    ? _buildEmptyState()
                    : _buildGroceryList(),
      ),
    );
  }
}
