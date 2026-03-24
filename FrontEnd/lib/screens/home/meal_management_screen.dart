import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../core/navigation/app_navigation.dart';
import '../../core/network/api_client.dart';
import '../../theme/app_colors.dart';
import '../../widgets/neu_components.dart';

class _EditableIngredientItem {
  _EditableIngredientItem({
    this.ingredientId,
    this.name = '',
    String quantity = '',
    this.unit = 'g',
  }) : quantityController = TextEditingController(text: quantity);

  String? ingredientId;
  String name;
  String unit;
  final TextEditingController quantityController;

  void dispose() {
    quantityController.dispose();
  }
}

class MealManagementScreen extends StatefulWidget {
  const MealManagementScreen({
    super.key,
    this.loadMealsOverride,
    this.loadIngredientsOverride,
    this.createMealOverride,
    this.updateMealOverride,
    this.deleteMealOverride,
  });

  final Future<List<Map<String, dynamic>>> Function(String search)?
      loadMealsOverride;
  final Future<List<Map<String, dynamic>>> Function()? loadIngredientsOverride;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic> payload)?
      createMealOverride;
  final Future<Map<String, dynamic>> Function(
    String mealId,
    Map<String, dynamic> payload,
  )? updateMealOverride;
  final Future<void> Function(String mealId)? deleteMealOverride;

  @override
  State<MealManagementScreen> createState() => _MealManagementScreenState();
}

class _MealManagementScreenState extends State<MealManagementScreen> {
  final TextEditingController _searchController = TextEditingController();
  final List<String> _ingredientUnits = const [
    'g',
    'kg',
    'ml',
    'l',
    'piece',
    'pack',
    'box',
    'bunch',
  ];

  List<Map<String, dynamic>> _meals = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadMeals();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadMeals({String? search}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final query = search ?? _searchController.text.trim();
      final items = await (widget.loadMealsOverride?.call(query) ??
          _loadMealsFromApi(query));

      if (!mounted) return;
      setState(() {
        _meals = items;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<List<Map<String, dynamic>>> _loadMealsFromApi(String search) async {
    final queryParts = <String>['page=1', 'limit=50', 'sortBy=name'];
    if (search.isNotEmpty) {
      queryParts.add('search=${Uri.encodeQueryComponent(search)}');
    }

    final response = await ApiClient.get('/meals?${queryParts.join('&')}');
    if (response.statusCode != 200) {
      throw Exception(
          _extractErrorMessage(response, 'Không thể tải danh sách món ăn'));
    }

    final decoded = json.decode(response.body);
    final rawItems = decoded is Map<String, dynamic>
        ? List<Map<String, dynamic>>.from(decoded['data'] ?? const [])
        : List<Map<String, dynamic>>.from(decoded as List);

    return rawItems;
  }

  Future<List<Map<String, dynamic>>> _loadIngredientCatalog() async {
    if (widget.loadIngredientsOverride != null) {
      return widget.loadIngredientsOverride!();
    }

    final response =
        await ApiClient.get('/ingredients?page=1&limit=200&sortBy=name');
    if (response.statusCode != 200) {
      throw Exception(
        _extractErrorMessage(response, 'Không thể tải danh mục nguyên liệu'),
      );
    }

    final decoded = json.decode(response.body);
    final rawItems = decoded is Map<String, dynamic>
        ? List<Map<String, dynamic>>.from(decoded['data'] ?? const [])
        : List<Map<String, dynamic>>.from(decoded as List);

    return rawItems;
  }

  Future<Map<String, dynamic>> _createMeal(Map<String, dynamic> payload) async {
    if (widget.createMealOverride != null) {
      return widget.createMealOverride!(payload);
    }

    final response = await ApiClient.post(
      '/meals',
      authenticated: true,
      body: json.encode(payload),
    );

    if (response.statusCode != 201) {
      throw Exception(_extractErrorMessage(response, 'Không thể tạo món ăn'));
    }

    return Map<String, dynamic>.from(json.decode(response.body)['meal'] ?? {});
  }

  Future<Map<String, dynamic>> _updateMeal(
    String mealId,
    Map<String, dynamic> payload,
  ) async {
    if (widget.updateMealOverride != null) {
      return widget.updateMealOverride!(mealId, payload);
    }

    final response = await ApiClient.put(
      '/meals/$mealId',
      authenticated: true,
      body: json.encode(payload),
    );

    if (response.statusCode != 200) {
      throw Exception(
          _extractErrorMessage(response, 'Không thể cập nhật món ăn'));
    }

    return Map<String, dynamic>.from(json.decode(response.body)['meal'] ?? {});
  }

  Future<void> _deleteMeal(String mealId) async {
    if (widget.deleteMealOverride != null) {
      await widget.deleteMealOverride!(mealId);
      return;
    }

    final response = await ApiClient.delete(
      '/meals/$mealId',
      authenticated: true,
    );

    if (response.statusCode != 200) {
      throw Exception(_extractErrorMessage(response, 'Không thể xóa món ăn'));
    }
  }

  String _extractErrorMessage(http.Response response, String fallback) {
    try {
      final decoded = json.decode(response.body);
      if (decoded is Map<String, dynamic>) {
        return decoded['error']?.toString() ??
            decoded['message']?.toString() ??
            fallback;
      }
    } catch (_) {
      // ignore decode errors
    }

    return fallback;
  }

  String _formatIngredientPreview(dynamic items) {
    final ingredientList = items is List ? items : const [];
    if (ingredientList.isEmpty) {
      return 'No ingredients';
    }

    return '${ingredientList.length} ingredient${ingredientList.length == 1 ? '' : 's'}';
  }

  Future<void> _showMealEditor({Map<String, dynamic>? meal}) async {
    final isEditing = meal != null;
    late final List<Map<String, dynamic>> ingredientCatalog;

    try {
      ingredientCatalog = await _loadIngredientCatalog();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (!mounted) return;

    final nameController =
        TextEditingController(text: meal?['name']?.toString() ?? '');
    final groupController =
        TextEditingController(text: meal?['group']?.toString() ?? '');
    final caloriesController =
        TextEditingController(text: meal?['calories']?.toString() ?? '');
    final proteinController =
        TextEditingController(text: meal?['protein']?.toString() ?? '');
    final fatController =
        TextEditingController(text: meal?['fat']?.toString() ?? '');
    final carbsController =
        TextEditingController(text: meal?['carbs']?.toString() ?? '');
    final instructionsController =
        TextEditingController(text: meal?['instructions']?.toString() ?? '');
    final imageUrlController =
        TextEditingController(text: meal?['image_url']?.toString() ?? '');
    final editableIngredients =
        (((meal?['ingredientItems'] as List?) ?? const [])
                .map((item) => Map<String, dynamic>.from(item as Map))
                .map(
                  (item) => _EditableIngredientItem(
                    ingredientId: item['ingredientId']?.toString(),
                    name: item['name']?.toString() ?? '',
                    quantity: item['quantity']?.toString() ?? '',
                    unit: item['unit']?.toString().isNotEmpty == true
                        ? item['unit'].toString()
                        : 'g',
                  ),
                )
                .toList())
            .cast<_EditableIngredientItem>();

    if (editableIngredients.isEmpty) {
      if (ingredientCatalog.length == 1) {
        final onlyIngredient = ingredientCatalog.first;
        editableIngredients.add(
          _EditableIngredientItem(
            ingredientId: onlyIngredient['_id']?.toString(),
            name: onlyIngredient['name']?.toString() ?? '',
            unit: onlyIngredient['unit']?.toString().isNotEmpty == true
                ? onlyIngredient['unit'].toString()
                : 'g',
          ),
        );
      } else {
        editableIngredients.add(_EditableIngredientItem());
      }
    }

    final formKey = GlobalKey<FormState>();
    var isSaving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> submit() async {
              if (!(formKey.currentState?.validate() ?? false)) {
                return;
              }

              final ingredientItems = editableIngredients
                  .where((item) => item.name.trim().isNotEmpty)
                  .map(
                    (item) => {
                      'ingredientId': item.ingredientId,
                      'name': item.name.trim(),
                      'quantity':
                          num.tryParse(item.quantityController.text.trim()) ??
                              0,
                      'unit': item.unit,
                    },
                  )
                  .where((item) => (item['quantity'] as num) > 0)
                  .toList();

              if (ingredientItems.isEmpty) {
                ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(
                    content:
                        Text('Vui lòng chọn ít nhất 1 nguyên liệu hợp lệ.'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              final payload = <String, dynamic>{
                'name': nameController.text.trim(),
                'group': groupController.text.trim(),
                'calories': num.tryParse(caloriesController.text.trim()) ?? 0,
                'protein': num.tryParse(proteinController.text.trim()) ?? 0,
                'fat': num.tryParse(fatController.text.trim()) ?? 0,
                'carbs': num.tryParse(carbsController.text.trim()) ?? 0,
                'ingredientItems': ingredientItems,
                'instructions': instructionsController.text.trim(),
                'image_url': imageUrlController.text.trim(),
              };

              final navigator = Navigator.of(context);
              final messenger = ScaffoldMessenger.of(this.context);
              setModalState(() => isSaving = true);

              try {
                if (isEditing) {
                  await _updateMeal(meal['_id'].toString(), payload);
                } else {
                  await _createMeal(payload);
                }

                if (!mounted) return;
                navigator.pop();
                await _loadMeals();
                if (!mounted) return;
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      isEditing
                          ? 'Đã cập nhật món ăn thành công.'
                          : 'Đã tạo món ăn thành công.',
                    ),
                    backgroundColor: AppColors.primary,
                  ),
                );
              } catch (error) {
                if (!mounted) return;
                messenger.showSnackBar(
                  SnackBar(
                    content:
                        Text(error.toString().replaceFirst('Exception: ', '')),
                    backgroundColor: Colors.red,
                  ),
                );
              } finally {
                setModalState(() => isSaving = false);
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: NeuCard(
                padding: const EdgeInsets.all(20),
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isEditing ? 'Edit Meal' : 'Create Meal',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildInputField(nameController, 'Meal name',
                            validator: _requiredValidator),
                        const SizedBox(height: 12),
                        _buildInputField(groupController, 'Group',
                            validator: _requiredValidator),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                                child: _buildInputField(
                                    caloriesController, 'Calories',
                                    keyboardType: TextInputType.number)),
                            const SizedBox(width: 12),
                            Expanded(
                                child: _buildInputField(
                                    proteinController, 'Protein',
                                    keyboardType: TextInputType.number)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                                child: _buildInputField(fatController, 'Fat',
                                    keyboardType: TextInputType.number)),
                            const SizedBox(width: 12),
                            Expanded(
                                child: _buildInputField(
                                    carbsController, 'Carbs',
                                    keyboardType: TextInputType.number)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Structured Ingredients',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...List.generate(editableIngredients.length, (index) {
                          final item = editableIngredients[index];

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 5,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: AppColors.background,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: AppColors.backgroundLight,
                                      ),
                                    ),
                                    child: DropdownButtonFormField<String>(
                                      key: ValueKey(
                                          'meal-ingredient-dropdown-$index-${item.name}'),
                                      initialValue: item.name.isNotEmpty
                                          ? item.name
                                          : null,
                                      isExpanded: true,
                                      decoration: const InputDecoration(
                                        labelText: 'Ingredient',
                                        labelStyle: TextStyle(
                                          color: AppColors.textSecondary,
                                        ),
                                        border: InputBorder.none,
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 14,
                                        ),
                                      ),
                                      items: ingredientCatalog
                                          .map(
                                            (ingredient) =>
                                                DropdownMenuItem<String>(
                                              value: ingredient['name']
                                                      ?.toString() ??
                                                  '',
                                              child: Text(
                                                ingredient['name']
                                                        ?.toString() ??
                                                    '',
                                              ),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: (value) {
                                        final matched =
                                            ingredientCatalog.firstWhere(
                                          (ingredient) =>
                                              ingredient['name']?.toString() ==
                                              value,
                                          orElse: () => <String, dynamic>{},
                                        );

                                        setModalState(() {
                                          item.name = value ?? '';
                                          item.ingredientId =
                                              matched['_id']?.toString();
                                          item.unit = matched['unit']
                                                      ?.toString()
                                                      .isNotEmpty ==
                                                  true
                                              ? matched['unit'].toString()
                                              : item.unit;
                                        });
                                      },
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 2,
                                  child: _buildInputField(
                                    item.quantityController,
                                    'Qty',
                                    keyboardType: TextInputType.number,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 2,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: AppColors.background,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: AppColors.backgroundLight,
                                      ),
                                    ),
                                    child: DropdownButtonFormField<String>(
                                      key: ValueKey(
                                          'meal-ingredient-unit-$index-${item.unit}'),
                                      initialValue:
                                          _ingredientUnits.contains(item.unit)
                                              ? item.unit
                                              : _ingredientUnits.first,
                                      isExpanded: true,
                                      decoration: const InputDecoration(
                                        isDense: true,
                                        border: InputBorder.none,
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 12,
                                        ),
                                      ),
                                      items: _ingredientUnits
                                          .map(
                                            (unit) => DropdownMenuItem<String>(
                                              value: unit,
                                              child: Text(unit),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: (value) {
                                        setModalState(() {
                                          item.unit = value ?? 'g';
                                        });
                                      },
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Remove ingredient row',
                                  onPressed: editableIngredients.length == 1
                                      ? null
                                      : () {
                                          setModalState(() {
                                            editableIngredients
                                                .removeAt(index)
                                                .dispose();
                                          });
                                        },
                                  icon: const Icon(Icons.remove_circle_outline),
                                ),
                              ],
                            ),
                          );
                        }),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () {
                              setModalState(() {
                                editableIngredients
                                    .add(_EditableIngredientItem());
                              });
                            },
                            icon: const Icon(Icons.add),
                            label: const Text('Add Ingredient'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildInputField(instructionsController, 'Instructions',
                            maxLines: 3),
                        const SizedBox(height: 12),
                        _buildInputField(imageUrlController, 'Image URL'),
                        const SizedBox(height: 20),
                        if (isSaving)
                          const Center(
                            child: CircularProgressIndicator(
                                color: AppColors.primary),
                          )
                        else
                          Row(
                            children: [
                              Expanded(
                                child: NeuButton(
                                  onTap: () => Navigator.of(context).pop(),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  child: const Text(
                                    'Cancel',
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: PrimaryButton(
                                  text: isEditing
                                      ? 'Save Changes'
                                      : 'Create Meal',
                                  onTap: submit,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _confirmDeleteMeal(Map<String, dynamic> meal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete meal?'),
        content:
            Text('Do you want to delete "${meal['name'] ?? 'this meal'}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    try {
      await _deleteMeal(meal['_id'].toString());
      if (!mounted) return;
      await _loadMeals();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã xóa món ăn.'),
          backgroundColor: AppColors.primary,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required';
    }

    return null;
  }

  Widget _buildInputField(
    TextEditingController controller,
    String label, {
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.backgroundLight),
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        validator: validator,
        style: const TextStyle(color: AppColors.textPrimary),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: AppColors.textSecondary),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Meal Management',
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
            tooltip: 'Open ingredient management',
            onPressed: () => AppNavigation.pushIngredientManagement(context),
            icon: const Icon(Icons.inventory_2_outlined),
          ),
          IconButton(
            tooltip: 'Create meal',
            onPressed: () => _showMealEditor(),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: NeuInput(
                      hintText: 'Search meals by name or group',
                      prefixIcon: Icons.search,
                      controller: _searchController,
                    ),
                  ),
                  const SizedBox(width: 12),
                  NeuIconButton(
                    icon: const Icon(Icons.tune, color: AppColors.primary),
                    onTap: () =>
                        _loadMeals(search: _searchController.text.trim()),
                    width: 48,
                    height: 48,
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () => _loadMeals(),
                child: _isLoading
                    ? const Center(
                        child:
                            CircularProgressIndicator(color: AppColors.primary),
                      )
                    : _errorMessage != null
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(20),
                            children: [
                              NeuCard(
                                child: Column(
                                  children: [
                                    const Icon(
                                      Icons.error_outline,
                                      color: Colors.red,
                                      size: 40,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      _errorMessage!,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                          color: AppColors.textSecondary),
                                    ),
                                    const SizedBox(height: 16),
                                    PrimaryButton(
                                      text: 'Retry',
                                      onTap: _loadMeals,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          )
                        : _meals.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.all(20),
                                children: const [
                                  NeuCard(
                                    child: Column(
                                      children: [
                                        Icon(
                                          Icons.restaurant_menu,
                                          color: AppColors.textTertiary,
                                          size: 40,
                                        ),
                                        SizedBox(height: 12),
                                        Text(
                                          'No meals found yet',
                                          style: TextStyle(
                                            color: AppColors.textPrimary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding:
                                    const EdgeInsets.fromLTRB(20, 0, 20, 24),
                                itemCount: _meals.length,
                                itemBuilder: (context, index) {
                                  final meal = _meals[index];
                                  final ingredientItems =
                                      (meal['ingredientItems'] as List?) ??
                                          meal['ingredients'] as List? ??
                                          const [];

                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: NeuCard(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      meal['name']
                                                              ?.toString() ??
                                                          'Unnamed Meal',
                                                      style: const TextStyle(
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: AppColors
                                                            .textPrimary,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      '${meal['group'] ?? 'No group'} • ${meal['calories'] ?? 0} kcal',
                                                      style: const TextStyle(
                                                        color: AppColors
                                                            .textSecondary,
                                                        fontSize: 13,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              IconButton(
                                                tooltip: 'Edit meal',
                                                onPressed: () =>
                                                    _showMealEditor(meal: meal),
                                                icon: const Icon(
                                                    Icons.edit_outlined),
                                              ),
                                              IconButton(
                                                tooltip: 'Delete meal',
                                                onPressed: () =>
                                                    _confirmDeleteMeal(meal),
                                                icon: const Icon(
                                                    Icons.delete_outline),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 12),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            children: [
                                              _buildInfoChip(
                                                  _formatIngredientPreview(
                                                      ingredientItems)),
                                              _buildInfoChip(
                                                  'Protein ${meal['protein'] ?? 0}g'),
                                              _buildInfoChip(
                                                  'Fat ${meal['fat'] ?? 0}g'),
                                              _buildInfoChip(
                                                  'Carbs ${meal['carbs'] ?? 0}g'),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        onPressed: () => _showMealEditor(),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Add Meal',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildInfoChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.primaryDark,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
