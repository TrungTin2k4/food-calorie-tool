// lib/screens/setup/activity_selection_screen.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../theme/app_colors.dart';
import '../../widgets/neu_components.dart';

class ActivitySelectionScreen extends StatefulWidget {
  final Function(String) onActivitySelected;

  const ActivitySelectionScreen({super.key, required this.onActivitySelected});

  @override
  State<ActivitySelectionScreen> createState() =>
      _ActivitySelectionScreenState();
}

class _ActivitySelectionScreenState extends State<ActivitySelectionScreen> {
  String? _activityLevel;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildProgressBar(),
            const SizedBox(height: 32),
            _buildTitle(),
            const SizedBox(height: 48),
            Expanded(
              child: _buildOptionsList(),
            ),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          NeuIconButton(
            icon: const Icon(Icons.arrow_back_ios_new,
                size: 20, color: AppColors.textPrimary),
            onTap: () => Navigator.pop(context),
          ),
          const Text(
            'STEP 3 OF 3',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 48), // Balance the icon width
        ],
      ),
    );
  }

  Widget _buildProgressBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Stack(
        children: [
          Container(
            height: 8,
            decoration: BoxDecoration(
              color: AppColors.backgroundLight,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Container(
            height: 8,
            width: double.infinity, // 100% since it's the last step
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitle() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'What is your activity level?',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 12),
          Text(
            'This helps us calculate your daily caloric needs and personalize your meal plan.',
            style: TextStyle(
              fontSize: 15,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionsList() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      children: [
        _buildOptionItem('Sedentary', 'Little to no exercise', 'sedentary',
            Icons.airline_seat_recline_normal),
        _buildOptionItem('Lightly Active', '1-3 days per week',
            'lightly_active', Icons.directions_walk),
        _buildOptionItem('Moderately Active', '3-5 days per week',
            'moderately_active', Icons.fitness_center),
        _buildOptionItem(
            'Very Active', '6-7 days per week', 'very_active', Icons.bolt),
      ],
    );
  }

  Widget _buildOptionItem(
      String title, String subtitle, String value, IconData icon) {
    final isSelected = _activityLevel == value;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: GestureDetector(
        onTap: () {
          setState(() {
            _activityLevel = value;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          decoration: isSelected
              ? BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primaryLight, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      offset: const Offset(0, 4),
                      blurRadius: 12,
                    ),
                  ],
                )
              : BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.transparent, width: 2),
                  boxShadow: const [
                    BoxShadow(
                        color: AppColors.shadowDarkLighter,
                        offset: Offset(4, 4),
                        blurRadius: 8),
                    BoxShadow(
                        color: AppColors.shadowLight,
                        offset: Offset(-4, -4),
                        blurRadius: 8),
                  ],
                ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary.withValues(alpha: 0.1)
                      : AppColors.backgroundLight,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color:
                      isSelected ? AppColors.primary : AppColors.textTertiary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isSelected
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.textTertiary),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                const Icon(Icons.check_circle,
                    color: AppColors.primary, size: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: NeuButton(
              onTap: _activityLevel == null
                  ? null
                  : () {
                      SharedPreferences.getInstance().then((prefs) {
                        prefs.setString('activity_level', _activityLevel!);
                      });
                      widget.onActivitySelected(_activityLevel!);
                    },
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'Complete Setup',
                style: TextStyle(
                  color: _activityLevel == null
                      ? AppColors.textTertiary
                      : AppColors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
