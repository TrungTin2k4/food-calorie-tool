// lib/screens/home/home_screen.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/navigation/app_navigation.dart';
import '../../core/services/profile_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/bottom_nav_bar.dart';
import 'fitness_form.dart';
import 'meal_suggestion_screen.dart';
import 'schedule_screen.dart';
import 'personal_screen.dart';
import 'family_budget_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.initialIndex = 1});

  final int initialIndex;

  @override
  HomeScreenState createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  late int _selectedIndex;

  // 5 Pages corresponding to 5 Nav Tabs
  final List<Widget> _pages = const [
    FitnessForm(), // Home
    MealSuggestionScreen(), // Discover
    ScheduleScreen(), // Meal Plan
    FamilyBudgetScreen(), // Grocery
    PersonalScreen(), // Profile
  ];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialIndex != widget.initialIndex) {
      setState(() {
        _selectedIndex = widget.initialIndex;
      });
    }
  }

  Future<bool> _checkActivityLevel() async {
    await ProfileService.syncProfileToLocal();
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('activity_level') != null;
  }

  void _onItemTapped(int index) async {
    if (index == 1 || index == 2) {
      if (!(await _checkActivityLevel())) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Vui lòng hoàn tất thông tin cân nặng và vận động.'),
            backgroundColor: AppColors.primary,
          ),
        );
        return;
      }
    }

    if (!mounted) return;
    AppNavigation.goToHome(context, tab: index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: CustomBottomNavBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
      ),
    );
  }
}
