import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/config/app_config.dart';
import '../../core/navigation/app_navigation.dart';
import '../../theme/app_colors.dart';
import '../../widgets/neu_components.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  Future<void> _copyToClipboard(
      BuildContext context, String value, String label) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copied to clipboard'),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  Widget _buildActionCard({
    required BuildContext context,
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
            child: Icon(icon, color: AppColors.primary),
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

  Widget _buildEndpointTile(
    BuildContext context, {
    required String label,
    required String value,
  }) {
    return NeuCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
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
                SelectableText(
                  value,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          NeuButton(
            onTap: () => _copyToClipboard(context, value, label),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: const Text(
              'Copy',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const docsUrl = '${AppConfig.apiBaseUrl}/docs';
    const openApiUrl = '${AppConfig.apiBaseUrl}/openapi.json';
    const healthUrl = '${AppConfig.apiBaseUrl}/health';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Admin CMS',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NeuCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ADMIN TOOLS',
                      style: TextStyle(
                        color: AppColors.textTertiary,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Use this area to manage meals, ingredients, and operational endpoints from one place.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Role: ADMIN',
                        style: TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _buildActionCard(
                context: context,
                icon: Icons.restaurant_menu,
                title: 'Meal Management',
                description: 'Create, edit, search, and delete meals.',
                onTap: () => AppNavigation.pushMealManagement(context),
              ),
              const SizedBox(height: 12),
              _buildActionCard(
                context: context,
                icon: Icons.inventory_2_outlined,
                title: 'Ingredient Management',
                description:
                    'Maintain pricing, aliases, units, and categories.',
                onTap: () => AppNavigation.pushIngredientManagement(context),
              ),
              const SizedBox(height: 12),
              _buildActionCard(
                context: context,
                icon: Icons.receipt_long,
                title: 'Saved Family Plans',
                description: 'Inspect saved plans and ingredient costs.',
                onTap: () => AppNavigation.pushSavedFamilyPlans(context),
              ),
              const SizedBox(height: 12),
              _buildActionCard(
                context: context,
                icon: Icons.shopping_basket_outlined,
                title: 'Weekly Grocery List',
                description:
                    'Review aggregated grocery items from meal history.',
                onTap: () => AppNavigation.pushGroceryList(context),
              ),
              const SizedBox(height: 28),
              const Text(
                'SYSTEM ENDPOINTS',
                style: TextStyle(
                  color: AppColors.textTertiary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              _buildEndpointTile(context,
                  label: 'Swagger Docs', value: docsUrl),
              const SizedBox(height: 12),
              _buildEndpointTile(context,
                  label: 'OpenAPI JSON', value: openApiUrl),
              const SizedBox(height: 12),
              _buildEndpointTile(context,
                  label: 'Health Check', value: healthUrl),
            ],
          ),
        ),
      ),
    );
  }
}
