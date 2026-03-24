import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../screens/auth/register_screen.dart';
import '../../screens/auth/login_screen.dart';
import '../../screens/home/admin_dashboard_screen.dart';
import '../../screens/home/home_screen.dart';
import '../../screens/home/ingredient_price_screen.dart';
import '../../screens/home/ingredient_management_screen.dart';
import '../../screens/home/meal_management_screen.dart';
import '../../screens/home/reminder_settings_screen.dart';
import '../../screens/home/saved_family_meals_screen.dart';
import '../../screens/setup/personal_info_screen.dart';
import 'app_router.dart';

class AppNavigation {
  static void goToHome(
    BuildContext context, {
    int tab = 1,
    WidgetBuilder? fallbackBuilder,
  }) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.goNamed(
        AppRouteNames.home,
        queryParameters: {'tab': '$tab'},
      );
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: fallbackBuilder ?? (_) => HomeScreen(initialIndex: tab),
      ),
    );
  }

  static void goToSetup(
    BuildContext context, {
    WidgetBuilder? fallbackBuilder,
  }) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.goNamed(AppRouteNames.setup);
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: fallbackBuilder ?? (_) => const PersonalInfoScreen(),
      ),
    );
  }

  static void goToLogin(
    BuildContext context, {
    WidgetBuilder? fallbackBuilder,
  }) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.goNamed(AppRouteNames.login);
      return;
    }

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: fallbackBuilder ?? (_) => const LoginScreen(),
      ),
      (route) => false,
    );
  }

  static Future<void> pushRegister(
    BuildContext context, {
    WidgetBuilder? fallbackBuilder,
  }) async {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      await context.pushNamed(AppRouteNames.register);
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: fallbackBuilder ?? (_) => const RegisterScreen(),
      ),
    );
  }

  static Future<void> pushMealManagement(BuildContext context) async {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      await context.pushNamed(AppRouteNames.mealManagement);
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const MealManagementScreen()),
    );
  }

  static Future<void> pushAdminDashboard(BuildContext context) async {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      await context.pushNamed(AppRouteNames.adminDashboard);
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
    );
  }

  static Future<void> pushIngredientManagement(BuildContext context) async {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      await context.pushNamed(AppRouteNames.ingredientManagement);
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const IngredientManagementScreen()),
    );
  }

  static Future<void> pushSavedFamilyPlans(BuildContext context) async {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      await context.pushNamed(AppRouteNames.savedFamilyPlans);
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SavedFamilyMealsScreen()),
    );
  }

  static Future<void> pushGroceryList(BuildContext context) async {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      await context.pushNamed(AppRouteNames.groceryList);
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const IngredientPriceScreen()),
    );
  }

  static Future<void> pushReminderSettings(BuildContext context) async {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      await context.pushNamed(AppRouteNames.reminderSettings);
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ReminderSettingsScreen()),
    );
  }
}
