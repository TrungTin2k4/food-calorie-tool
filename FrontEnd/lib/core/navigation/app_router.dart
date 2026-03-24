import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../screens/auth/login_screen.dart';
import '../../screens/auth/register_screen.dart';
import '../../screens/home/admin_dashboard_screen.dart';
import '../../screens/home/home_screen.dart';
import '../../screens/home/ingredient_price_screen.dart';
import '../../screens/home/ingredient_management_screen.dart';
import '../../screens/home/meal_management_screen.dart';
import '../../screens/home/reminder_settings_screen.dart';
import '../../screens/home/saved_family_meals_screen.dart';
import '../../screens/setup/personal_info_screen.dart';
import '../services/profile_service.dart';
import '../services/session_service.dart';

class AppRouteNames {
  static const root = 'root';
  static const login = 'login';
  static const register = 'register';
  static const setup = 'setup';
  static const home = 'home';
  static const adminDashboard = 'adminDashboard';
  static const mealManagement = 'mealManagement';
  static const ingredientManagement = 'ingredientManagement';
  static const reminderSettings = 'reminderSettings';
  static const groceryList = 'groceryList';
  static const savedFamilyPlans = 'savedFamilyPlans';
}

class AppRoutes {
  static const rootPath = '/';
  static const loginPath = '/login';
  static const registerPath = '/register';
  static const setupPath = '/setup';
  static const homePath = '/home';
  static const adminDashboardPath = '/admin';
  static const mealManagementPath = '/manage/meals';
  static const ingredientManagementPath = '/manage/ingredients';
  static const reminderSettingsPath = '/settings/reminders';
  static const groceryListPath = '/grocery';
  static const savedFamilyPlansPath = '/family/saved';

  static String homeLocation({int tab = 1}) => '$homePath?tab=$tab';
}

class AppRouter {
  AppRouter({
    this.hasSessionOverride,
    this.syncProfileOverride,
    this.syncPreferencesOverride,
    this.preferencesOverride,
    this.loginBuilder,
    this.registerBuilder,
    this.setupBuilder,
    this.homeBuilder,
    this.adminDashboardBuilder,
    this.mealManagementBuilder,
    this.ingredientManagementBuilder,
    this.reminderSettingsBuilder,
    this.groceryListBuilder,
    this.savedFamilyPlansBuilder,
  });

  final Future<bool> Function()? hasSessionOverride;
  final Future<void> Function()? syncProfileOverride;
  final Future<void> Function()? syncPreferencesOverride;
  final Future<SharedPreferences> Function()? preferencesOverride;
  final Widget Function()? loginBuilder;
  final Widget Function()? registerBuilder;
  final Widget Function()? setupBuilder;
  final Widget Function(int initialIndex)? homeBuilder;
  final Widget Function()? adminDashboardBuilder;
  final Widget Function()? mealManagementBuilder;
  final Widget Function()? ingredientManagementBuilder;
  final Widget Function()? reminderSettingsBuilder;
  final Widget Function()? groceryListBuilder;
  final Widget Function()? savedFamilyPlansBuilder;

  Future<bool> _hasSession() {
    return hasSessionOverride?.call() ?? SessionService.hasSession();
  }

  Future<void> _syncProfile() {
    return syncProfileOverride?.call() ?? ProfileService.syncProfileToLocal();
  }

  Future<void> _syncPreferences() {
    return syncPreferencesOverride?.call() ??
        ProfileService.syncPreferencesToLocal();
  }

  Future<SharedPreferences> _prefs() {
    return preferencesOverride?.call() ?? SharedPreferences.getInstance();
  }

  bool _isGuestLocation(String location) {
    return location == AppRoutes.loginPath ||
        location == AppRoutes.registerPath;
  }

  bool _isProtectedSetupException(String location) {
    return location == AppRoutes.setupPath;
  }

  bool _isAdminOnlyLocation(String location) {
    return location == AppRoutes.adminDashboardPath ||
        location == AppRoutes.mealManagementPath ||
        location == AppRoutes.ingredientManagementPath;
  }

  int _parseTabIndex(GoRouterState state) {
    final tab = int.tryParse(state.uri.queryParameters['tab'] ?? '1') ?? 1;
    if (tab < 0 || tab > 4) return 1;
    return tab;
  }

  Widget _buildLogin() => loginBuilder?.call() ?? const LoginScreen();
  Widget _buildRegister() => registerBuilder?.call() ?? const RegisterScreen();
  Widget _buildSetup() => setupBuilder?.call() ?? const PersonalInfoScreen();
  Widget _buildHome(int initialIndex) =>
      homeBuilder?.call(initialIndex) ?? HomeScreen(initialIndex: initialIndex);
  Widget _buildAdminDashboard() =>
      adminDashboardBuilder?.call() ?? const AdminDashboardScreen();
  Widget _buildMealManagement() =>
      mealManagementBuilder?.call() ?? const MealManagementScreen();
  Widget _buildIngredientManagement() =>
      ingredientManagementBuilder?.call() ?? const IngredientManagementScreen();
  Widget _buildReminderSettings() =>
      reminderSettingsBuilder?.call() ?? const ReminderSettingsScreen();
  Widget _buildGroceryList() =>
      groceryListBuilder?.call() ?? const IngredientPriceScreen();
  Widget _buildSavedFamilyPlans() =>
      savedFamilyPlansBuilder?.call() ?? const SavedFamilyMealsScreen();

  FutureOr<String?> _redirect(BuildContext context, GoRouterState state) async {
    final location = state.uri.path;
    final hasSession = await _hasSession();

    if (!hasSession) {
      if (_isGuestLocation(location)) {
        return null;
      }
      return AppRoutes.loginPath;
    }

    await _syncProfile();
    await _syncPreferences();

    final hasSessionAfterSync = await _hasSession();
    if (!hasSessionAfterSync) {
      return _isGuestLocation(location) ? null : AppRoutes.loginPath;
    }

    final prefs = await _prefs();
    final surveyCompleted = prefs.getBool('survey_completed') ?? false;
    final hasAge = prefs.getInt('age') != null;
    final hasGender = prefs.getString('gender') != null;
    final isAdmin = prefs.getString('userRole') == 'admin';
    final isSetupComplete = surveyCompleted && hasAge && hasGender;

    if (!isSetupComplete) {
      if (_isProtectedSetupException(location)) {
        return null;
      }
      return AppRoutes.setupPath;
    }

    if (_isGuestLocation(location) ||
        location == AppRoutes.setupPath ||
        location == AppRoutes.rootPath) {
      return AppRoutes.homeLocation();
    }

    if (_isAdminOnlyLocation(location) && !isAdmin) {
      return AppRoutes.homeLocation(tab: 4);
    }

    return null;
  }

  late final GoRouter router = GoRouter(
    initialLocation: AppRoutes.rootPath,
    redirect: _redirect,
    routes: [
      GoRoute(
        path: AppRoutes.rootPath,
        name: AppRouteNames.root,
        builder: (context, state) => const _RouterLoadingScreen(),
      ),
      GoRoute(
        path: AppRoutes.loginPath,
        name: AppRouteNames.login,
        builder: (context, state) => _buildLogin(),
      ),
      GoRoute(
        path: AppRoutes.registerPath,
        name: AppRouteNames.register,
        builder: (context, state) => _buildRegister(),
      ),
      GoRoute(
        path: AppRoutes.setupPath,
        name: AppRouteNames.setup,
        builder: (context, state) => _buildSetup(),
      ),
      GoRoute(
        path: AppRoutes.homePath,
        name: AppRouteNames.home,
        builder: (context, state) => _buildHome(_parseTabIndex(state)),
      ),
      GoRoute(
        path: AppRoutes.adminDashboardPath,
        name: AppRouteNames.adminDashboard,
        builder: (context, state) => _buildAdminDashboard(),
      ),
      GoRoute(
        path: AppRoutes.mealManagementPath,
        name: AppRouteNames.mealManagement,
        builder: (context, state) => _buildMealManagement(),
      ),
      GoRoute(
        path: AppRoutes.ingredientManagementPath,
        name: AppRouteNames.ingredientManagement,
        builder: (context, state) => _buildIngredientManagement(),
      ),
      GoRoute(
        path: AppRoutes.reminderSettingsPath,
        name: AppRouteNames.reminderSettings,
        builder: (context, state) => _buildReminderSettings(),
      ),
      GoRoute(
        path: AppRoutes.groceryListPath,
        name: AppRouteNames.groceryList,
        builder: (context, state) => _buildGroceryList(),
      ),
      GoRoute(
        path: AppRoutes.savedFamilyPlansPath,
        name: AppRouteNames.savedFamilyPlans,
        builder: (context, state) => _buildSavedFamilyPlans(),
      ),
    ],
  );
}

class _RouterLoadingScreen extends StatelessWidget {
  const _RouterLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}
