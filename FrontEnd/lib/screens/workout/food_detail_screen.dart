// lib/screens/workout/food_detail_screen.dart
import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../../core/services/meal_interaction_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/neu_components.dart';

class FoodDetailScreen extends StatefulWidget {
  final Map meal;
  final Future<Map<String, dynamic>> Function()? interactionOverride;
  final Future<Map<String, dynamic>> Function(String mealId, bool? isFavorite)?
      toggleFavoriteOverride;
  final Future<Map<String, dynamic>> Function(String mealId, String? sentiment)?
      setFeedbackOverride;

  const FoodDetailScreen({
    super.key,
    required this.meal,
    this.interactionOverride,
    this.toggleFavoriteOverride,
    this.setFeedbackOverride,
  });

  @override
  State<FoodDetailScreen> createState() => _FoodDetailScreenState();
}

class _FoodDetailScreenState extends State<FoodDetailScreen> {
  late bool _isFavorite;
  String? _feedbackSentiment;

  Map<String, dynamic> get _meal => Map<String, dynamic>.from(widget.meal);
  String? get _mealId =>
      _meal['_id']?.toString() ?? _meal['mealId']?.toString();

  @override
  void initState() {
    super.initState();
    _isFavorite = widget.meal['isFavorite'] == true;
    _feedbackSentiment = widget.meal['feedbackSentiment']?.toString();
    _loadInteractionState();
  }

  Future<void> _loadInteractionState() async {
    if (_mealId == null || _mealId!.isEmpty) return;

    try {
      final interactions = await (widget.interactionOverride?.call() ??
          MealInteractionService.fetchInteractions());
      final favoriteIds =
          List<String>.from(interactions['favoriteMealIds'] ?? const []);
      final feedbackMap = Map<String, dynamic>.from(
          interactions['feedbackByMealId'] ?? const {});

      if (!mounted) return;
      setState(() {
        _isFavorite = favoriteIds.contains(_mealId);
        final feedback = feedbackMap[_mealId];
        if (feedback is Map<String, dynamic>) {
          _feedbackSentiment = feedback['sentiment']?.toString();
        }
      });
    } catch (_) {
      // Ignore interaction sync failures.
    }
  }

  Future<void> _toggleFavorite() async {
    if (_mealId == null || _mealId!.isEmpty) return;
    final previous = _isFavorite;

    setState(() {
      _isFavorite = !previous;
    });

    try {
      final result =
          await (widget.toggleFavoriteOverride?.call(_mealId!, !previous) ??
              MealInteractionService.toggleFavorite(_mealId!,
                  isFavorite: !previous));

      if (!mounted) return;
      setState(() {
        _isFavorite = result['isFavorite'] == true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isFavorite = previous;
      });
    }
  }

  Future<void> _setFeedback(String? sentiment) async {
    if (_mealId == null || _mealId!.isEmpty) return;
    final nextSentiment = _feedbackSentiment == sentiment ? null : sentiment;
    final previous = _feedbackSentiment;

    setState(() {
      _feedbackSentiment = nextSentiment;
    });

    try {
      final result =
          await (widget.setFeedbackOverride?.call(_mealId!, nextSentiment) ??
              MealInteractionService.setFeedback(_mealId!,
                  sentiment: nextSentiment));

      if (!mounted) return;
      setState(() {
        _feedbackSentiment = result['feedback'] is Map<String, dynamic>
            ? result['feedback']['sentiment']?.toString()
            : result['sentiment']?.toString();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _feedbackSentiment = previous;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          _buildHeroImage(),
          _buildTopButtons(context),
          DraggableScrollableSheet(
            initialChildSize: 0.58,
            minChildSize: 0.55,
            maxChildSize: 0.9,
            builder: (context, scrollController) {
              return Container(
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                  boxShadow: [
                    BoxShadow(
                        color: Color(0x20000000),
                        blurRadius: 20,
                        offset: Offset(0, -4)),
                  ],
                ),
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 24),
                          decoration: BoxDecoration(
                            color:
                                AppColors.textTertiary.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      Text(
                        _meal['name'] ?? 'Meal Details',
                        style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _buildMetaChip(Icons.schedule, '25 mins'),
                          const SizedBox(width: 16),
                          _buildMetaChip(Icons.local_fire_department,
                              '${_meal['calories'] ?? 0} kcal'),
                          const SizedBox(width: 16),
                          _buildMetaChip(Icons.star, '4.8 (120)'),
                        ],
                      ),
                      const SizedBox(height: 28),
                      Row(
                        children: [
                          _buildColorMacro('${_meal['protein'] ?? 0}g',
                              'Protein', const Color(0xFFFF6B6B)),
                          const SizedBox(width: 12),
                          _buildColorMacro('${_meal['fat'] ?? 0}g', 'Fat',
                              const Color(0xFFF59E0B)),
                          const SizedBox(width: 12),
                          _buildColorMacro('${_meal['carbs'] ?? 0}g', 'Carbs',
                              const Color(0xFF8B5CF6)),
                        ],
                      ),
                      const SizedBox(height: 24),
                      _buildFeedbackSection(),
                      const SizedBox(height: 24),
                      _buildIngredientsSection(),
                      const SizedBox(height: 24),
                      if (_meal['instructions'] != null &&
                          _meal['instructions'].toString().isNotEmpty)
                        _buildInstructionsSection(),
                    ],
                  ),
                ),
              );
            },
          ),
          _buildBottomButton(),
        ],
      ),
    );
  }

  Widget _buildHeroImage() {
    return SizedBox(
      height: 380,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _meal['image_url'] != null && _meal['image_url'].toString().isNotEmpty
              ? Image.network(
                  AppConfig.apiAssetUrl(_meal['image_url'].toString()),
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: AppColors.backgroundLight,
                    child: const Icon(Icons.fastfood,
                        size: 80, color: AppColors.textTertiary),
                  ),
                )
              : Container(
                  color: AppColors.backgroundLight,
                  child: const Icon(Icons.fastfood,
                      size: 80, color: AppColors.textTertiary),
                ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  AppColors.background.withValues(alpha: 0.8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopButtons(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            NeuIconButton(
              icon: const Icon(Icons.arrow_back,
                  size: 22, color: AppColors.textPrimary),
              onTap: () => Navigator.pop(context),
            ),
            NeuIconButton(
              icon: Icon(
                _isFavorite ? Icons.favorite : Icons.favorite_border,
                size: 22,
                color: _isFavorite ? Colors.redAccent : AppColors.textPrimary,
              ),
              onTap: _toggleFavorite,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetaChip(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(text,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _buildColorMacro(String value, String label, Color color) {
    return Expanded(
      child: NeuCard(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Column(
          children: [
            Text(value,
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 4),
            Text(label.toUpperCase(),
                style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.0,
                    color: AppColors.textTertiary)),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedbackSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Meal Feedback',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: NeuButton(
                onTap: () => _setFeedback('like'),
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.thumb_up_alt_outlined,
                      color: _feedbackSentiment == 'like'
                          ? AppColors.primary
                          : AppColors.textSecondary,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Like',
                      style: TextStyle(
                        color: _feedbackSentiment == 'like'
                            ? AppColors.primary
                            : AppColors.textSecondary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: NeuButton(
                onTap: () => _setFeedback('dislike'),
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.thumb_down_alt_outlined,
                      color: _feedbackSentiment == 'dislike'
                          ? Colors.redAccent
                          : AppColors.textSecondary,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Dislike',
                      style: TextStyle(
                        color: _feedbackSentiment == 'dislike'
                            ? Colors.redAccent
                            : AppColors.textSecondary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildIngredientsSection() {
    final ingredients = _meal['ingredients'];
    if (ingredients == null || (ingredients is List && ingredients.isEmpty)) {
      return const SizedBox.shrink();
    }

    List<String> ingredientList = [];
    if (ingredients is List) {
      ingredientList = ingredients.map((e) => e.toString()).toList();
    } else if (ingredients is String) {
      ingredientList = ingredients.split(',').map((e) => e.trim()).toList();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Ingredients',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary)),
            Text('${ingredientList.length} items',
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary)),
          ],
        ),
        const SizedBox(height: 16),
        ...ingredientList.map((ingredient) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: NeuCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.eco,
                          color: AppColors.primary, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        ingredient,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildInstructionsSection() {
    return NeuCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.lightbulb, color: AppColors.primary, size: 20),
              SizedBox(width: 8),
              Text("Chef's Tip",
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _meal['instructions'] ?? '',
            style: const TextStyle(
                fontSize: 14, color: AppColors.textSecondary, height: 1.6),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButton() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.background.withValues(alpha: 0.9),
        ),
        child: PrimaryButton(
          text: '🍳  Cook Now',
          onTap: () {},
        ),
      ),
    );
  }
}
