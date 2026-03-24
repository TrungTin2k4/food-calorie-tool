import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:doancn/core/navigation/app_router.dart';

class _StubScreen extends StatelessWidget {
  const _StubScreen(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: Text(label)),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('AppRouter redirects unauthenticated users to login',
      (tester) async {
    final router = AppRouter(
      hasSessionOverride: () async => false,
      loginBuilder: () => const _StubScreen('Router Login Stub'),
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router.router));
    await tester.pumpAndSettle();

    expect(find.text('Router Login Stub'), findsOneWidget);
  });

  testWidgets('AppRouter redirects incomplete profiles to setup',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'survey_completed': false,
    });

    final router = AppRouter(
      hasSessionOverride: () async => true,
      syncProfileOverride: () async {},
      syncPreferencesOverride: () async {},
      setupBuilder: () => const _StubScreen('Router Setup Stub'),
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router.router));
    await tester.pumpAndSettle();

    expect(find.text('Router Setup Stub'), findsOneWidget);
  });

  testWidgets('AppRouter opens home route with tab query parameter',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'survey_completed': true,
      'age': 25,
      'gender': 'male',
    });

    final router = AppRouter(
      hasSessionOverride: () async => true,
      syncProfileOverride: () async {},
      syncPreferencesOverride: () async {},
      homeBuilder: (tab) => _StubScreen('Router Home Tab $tab'),
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router.router));
    await tester.pumpAndSettle();

    expect(find.text('Router Home Tab 1'), findsOneWidget);

    router.router.go('/home?tab=3');
    await tester.pumpAndSettle();

    expect(find.text('Router Home Tab 3'), findsOneWidget);
  });

  testWidgets('AppRouter redirects non-admin users away from admin routes',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'survey_completed': true,
      'age': 25,
      'gender': 'male',
      'userRole': 'user',
    });

    final router = AppRouter(
      hasSessionOverride: () async => true,
      syncProfileOverride: () async {},
      syncPreferencesOverride: () async {},
      homeBuilder: (tab) => _StubScreen('Router Home Tab $tab'),
      adminDashboardBuilder: () => const _StubScreen('Admin Stub'),
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router.router));
    await tester.pumpAndSettle();

    router.router.go(AppRoutes.adminDashboardPath);
    await tester.pumpAndSettle();

    expect(find.text('Router Home Tab 4'), findsOneWidget);
    expect(find.text('Admin Stub'), findsNothing);
  });

  testWidgets('AppRouter opens admin dashboard for admin users',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'survey_completed': true,
      'age': 25,
      'gender': 'male',
      'userRole': 'admin',
    });

    final router = AppRouter(
      hasSessionOverride: () async => true,
      syncProfileOverride: () async {},
      syncPreferencesOverride: () async {},
      adminDashboardBuilder: () => const _StubScreen('Admin Stub'),
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router.router));
    await tester.pumpAndSettle();

    router.router.go(AppRoutes.adminDashboardPath);
    await tester.pumpAndSettle();

    expect(find.text('Admin Stub'), findsOneWidget);
  });
}
