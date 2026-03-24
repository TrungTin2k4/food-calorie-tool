import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../core/network/api_client.dart';
import '../../theme/app_colors.dart';
import '../../widgets/neu_components.dart';

class IngredientManagementScreen extends StatefulWidget {
  const IngredientManagementScreen({
    super.key,
    this.loadIngredientsOverride,
    this.createIngredientOverride,
    this.updateIngredientOverride,
    this.deleteIngredientOverride,
  });

  final Future<List<Map<String, dynamic>>> Function(String search)?
      loadIngredientsOverride;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic> payload)?
      createIngredientOverride;
  final Future<Map<String, dynamic>> Function(
    String ingredientId,
    Map<String, dynamic> payload,
  )? updateIngredientOverride;
  final Future<void> Function(String ingredientId)? deleteIngredientOverride;

  @override
  State<IngredientManagementScreen> createState() =>
      _IngredientManagementScreenState();
}

class _IngredientManagementScreenState
    extends State<IngredientManagementScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _ingredients = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadIngredients();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadIngredients({String? search}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final query = search ?? _searchController.text.trim();
      final items = await (widget.loadIngredientsOverride?.call(query) ??
          _loadIngredientsFromApi(query));

      if (!mounted) return;
      setState(() {
        _ingredients = items;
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

  Future<List<Map<String, dynamic>>> _loadIngredientsFromApi(
      String search) async {
    final queryParts = <String>['page=1', 'limit=50', 'sortBy=name'];
    if (search.isNotEmpty) {
      queryParts.add('search=${Uri.encodeQueryComponent(search)}');
    }

    final response =
        await ApiClient.get('/ingredients?${queryParts.join('&')}');
    if (response.statusCode != 200) {
      throw Exception(
        _extractErrorMessage(response, 'Khong the tai danh sach nguyen lieu'),
      );
    }

    final decoded = json.decode(response.body);
    final rawItems = decoded is Map<String, dynamic>
        ? List<Map<String, dynamic>>.from(decoded['data'] ?? const [])
        : List<Map<String, dynamic>>.from(decoded as List);

    return rawItems;
  }

  Future<Map<String, dynamic>> _createIngredient(
    Map<String, dynamic> payload,
  ) async {
    if (widget.createIngredientOverride != null) {
      return widget.createIngredientOverride!(payload);
    }

    final response = await ApiClient.post(
      '/ingredients',
      authenticated: true,
      body: json.encode(payload),
    );

    if (response.statusCode != 200) {
      throw Exception(
        _extractErrorMessage(response, 'Khong the tao nguyen lieu'),
      );
    }

    return Map<String, dynamic>.from(
        json.decode(response.body)['ingredient'] ?? {});
  }

  Future<Map<String, dynamic>> _updateIngredient(
    String ingredientId,
    Map<String, dynamic> payload,
  ) async {
    if (widget.updateIngredientOverride != null) {
      return widget.updateIngredientOverride!(ingredientId, payload);
    }

    final response = await ApiClient.put(
      '/ingredients/$ingredientId',
      authenticated: true,
      body: json.encode(payload),
    );

    if (response.statusCode != 200) {
      throw Exception(
        _extractErrorMessage(response, 'Khong the cap nhat nguyen lieu'),
      );
    }

    return Map<String, dynamic>.from(
        json.decode(response.body)['ingredient'] ?? {});
  }

  Future<void> _deleteIngredient(String ingredientId) async {
    if (widget.deleteIngredientOverride != null) {
      await widget.deleteIngredientOverride!(ingredientId);
      return;
    }

    final response = await ApiClient.delete(
      '/ingredients/$ingredientId',
      authenticated: true,
    );

    if (response.statusCode != 200) {
      throw Exception(
        _extractErrorMessage(response, 'Khong the xoa nguyen lieu'),
      );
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

  String _formatPrice(dynamic value) {
    final parsed = value is num ? value.toDouble() : double.tryParse('$value');
    if (parsed == null) return '0 d';
    return '${parsed.toStringAsFixed(0)} d';
  }

  String _formatAliases(dynamic aliases) {
    final aliasList = aliases is List
        ? aliases.map((e) => e.toString()).toList()
        : <String>[];
    if (aliasList.isEmpty) {
      return 'No aliases';
    }

    return aliasList.join(', ');
  }

  Future<void> _showIngredientEditor({Map<String, dynamic>? ingredient}) async {
    final isEditing = ingredient != null;
    final nameController =
        TextEditingController(text: ingredient?['name']?.toString() ?? '');
    final categoryController =
        TextEditingController(text: ingredient?['category']?.toString() ?? '');
    final priceController =
        TextEditingController(text: ingredient?['price']?.toString() ?? '');
    final unitController =
        TextEditingController(text: ingredient?['unit']?.toString() ?? '');
    final aliasesController = TextEditingController(
      text: ((ingredient?['aliases'] as List?) ?? const []).join(', '),
    );
    final imageUrlController =
        TextEditingController(text: ingredient?['image_url']?.toString() ?? '');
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

              final payload = <String, dynamic>{
                'name': nameController.text.trim(),
                'category': categoryController.text.trim(),
                'price': num.tryParse(priceController.text.trim()) ?? 0,
                'unit': unitController.text.trim(),
                'aliases': aliasesController.text
                    .split(',')
                    .map((item) => item.trim())
                    .where((item) => item.isNotEmpty)
                    .toList(),
                'image_url': imageUrlController.text.trim(),
              };

              final navigator = Navigator.of(context);
              final messenger = ScaffoldMessenger.of(this.context);
              setModalState(() => isSaving = true);

              try {
                if (isEditing) {
                  await _updateIngredient(
                      ingredient['_id'].toString(), payload);
                } else {
                  await _createIngredient(payload);
                }

                if (!mounted) return;
                navigator.pop();
                await _loadIngredients();
                if (!mounted) return;
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      isEditing
                          ? 'Da cap nhat nguyen lieu thanh cong.'
                          : 'Da tao nguyen lieu thanh cong.',
                    ),
                    backgroundColor: AppColors.primary,
                  ),
                );
              } catch (error) {
                if (!mounted) return;
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      error.toString().replaceFirst('Exception: ', ''),
                    ),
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
                          isEditing ? 'Edit Ingredient' : 'Create Ingredient',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildInputField(nameController, 'Ingredient name',
                            validator: _requiredValidator),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _buildInputField(
                                  categoryController, 'Category'),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildInputField(unitController, 'Unit',
                                  validator: _requiredValidator),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildInputField(priceController, 'Price',
                            keyboardType: TextInputType.number),
                        const SizedBox(height: 12),
                        _buildInputField(
                          aliasesController,
                          'Aliases (comma separated)',
                          maxLines: 2,
                        ),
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
                                      : 'Create Ingredient',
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

  Future<void> _confirmDeleteIngredient(Map<String, dynamic> ingredient) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete ingredient?'),
        content: Text(
          'Do you want to delete "${ingredient['name'] ?? 'this ingredient'}"?',
        ),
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

    if (confirmed != true) return;

    try {
      await _deleteIngredient(ingredient['_id'].toString());
      if (!mounted) return;
      await _loadIngredients();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Da xoa nguyen lieu.'),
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
          'Ingredient Management',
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
            tooltip: 'Create ingredient',
            onPressed: () => _showIngredientEditor(),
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
                      hintText: 'Search ingredients by name or category',
                      prefixIcon: Icons.search,
                      controller: _searchController,
                    ),
                  ),
                  const SizedBox(width: 12),
                  NeuIconButton(
                    icon: const Icon(Icons.tune, color: AppColors.primary),
                    onTap: () =>
                        _loadIngredients(search: _searchController.text.trim()),
                    width: 48,
                    height: 48,
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () => _loadIngredients(),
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
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    PrimaryButton(
                                      text: 'Retry',
                                      onTap: _loadIngredients,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          )
                        : _ingredients.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.all(20),
                                children: const [
                                  NeuCard(
                                    child: Column(
                                      children: [
                                        Icon(
                                          Icons.inventory_2_outlined,
                                          color: AppColors.textTertiary,
                                          size: 40,
                                        ),
                                        SizedBox(height: 12),
                                        Text(
                                          'No ingredients found yet',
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
                                itemCount: _ingredients.length,
                                itemBuilder: (context, index) {
                                  final ingredient = _ingredients[index];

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
                                                      ingredient['name']
                                                              ?.toString() ??
                                                          'Unnamed Ingredient',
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
                                                      '${ingredient['category'] ?? 'No category'} • ${_formatPrice(ingredient['price'])}',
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
                                                tooltip: 'Edit ingredient',
                                                onPressed: () =>
                                                    _showIngredientEditor(
                                                  ingredient: ingredient,
                                                ),
                                                icon: const Icon(
                                                    Icons.edit_outlined),
                                              ),
                                              IconButton(
                                                tooltip: 'Delete ingredient',
                                                onPressed: () =>
                                                    _confirmDeleteIngredient(
                                                  ingredient,
                                                ),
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
                                                'Unit ${ingredient['unit'] ?? '-'}',
                                              ),
                                              _buildInfoChip(
                                                _formatAliases(
                                                    ingredient['aliases']),
                                              ),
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
        onPressed: () => _showIngredientEditor(),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Add Ingredient',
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
