// lib/main.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/navigation/app_router.dart';
import 'core/services/notification_service.dart';
import 'core/services/profile_service.dart';
import 'core/services/session_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/setup/personal_info_screen.dart';
import 'providers/family_menu_provider.dart';
import 'providers/workout_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize date formatting for Vietnamese
  await initializeDateFormatting('vi', null);

  await NotificationService.initialize();

  if (await SessionService.hasSession()) {
    await ProfileService.syncProfileToLocal();
    await ProfileService.syncPreferencesToLocal();
    await NotificationService.scheduleFromPreferences();
  }

  runApp(const AppRoot());
}

class AppRoot extends StatelessWidget {
  const AppRoot({super.key, this.childOverride});

  final Widget? childOverride;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Provider cho tính năng Ngân sách gia đình
        ChangeNotifierProvider(
          create: (_) => FamilyMenuProvider(),
        ),

        // Provider cho Workout Challenge System
        ChangeNotifierProvider(
          create: (_) => WorkoutProvider(),
        ),
      ],
      child: childOverride ?? FitnessApp(),
    );
  }
}

class FitnessApp extends StatelessWidget {
  FitnessApp({super.key});

  final AppRouter _appRouter = AppRouter();

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Fitness Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF5F7F6),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF22C55E)),
        useMaterial3: true,
        fontFamily: 'Inter', // Assuming standard modern font
      ),
      routerConfig: _appRouter.router,
    );
  }
}

class AppEntryScreen extends StatelessWidget {
  const AppEntryScreen({
    super.key,
    this.hasSessionOverride,
    this.syncProfileOverride,
    this.preferencesOverride,
    this.loginBuilder,
    this.homeBuilder,
    this.personalInfoBuilder,
  });

  final Future<bool> Function()? hasSessionOverride;
  final Future<void> Function()? syncProfileOverride;
  final Future<SharedPreferences> Function()? preferencesOverride;
  final Widget Function()? loginBuilder;
  final Widget Function()? homeBuilder;
  final Widget Function()? personalInfoBuilder;

  Future<bool> _hasActiveSession() async {
    return hasSessionOverride?.call() ?? SessionService.hasSession();
  }

  Widget _buildLoginScreen() {
    return loginBuilder?.call() ?? const LoginScreen();
  }

  Widget _buildHomeScreen() {
    return homeBuilder?.call() ?? const HomeScreen();
  }

  Widget _buildPersonalInfoScreen() {
    return personalInfoBuilder?.call() ?? const PersonalInfoScreen();
  }

  Future<Widget> _resolveStartScreen() async {
    final hasSession = await _hasActiveSession();
    if (!hasSession) {
      return _buildLoginScreen();
    }

    await (syncProfileOverride?.call() ?? ProfileService.syncProfileToLocal());

    final hasSessionAfterSync = await _hasActiveSession();
    if (!hasSessionAfterSync) {
      return _buildLoginScreen();
    }

    final prefs =
        await (preferencesOverride?.call() ?? SharedPreferences.getInstance());
    final isCompleted = prefs.getBool('survey_completed') ?? false;
    final hasAge = prefs.getInt('age') != null;
    final hasGender = prefs.getString('gender') != null;

    if (isCompleted && hasAge && hasGender) {
      return _buildHomeScreen();
    }

    return _buildPersonalInfoScreen();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Widget>(
      future: _resolveStartScreen(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        return snapshot.data!;
      },
    );
  }
}
