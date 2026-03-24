import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:doancn/main.dart';
import 'package:doancn/providers/family_menu_provider.dart';
import 'package:doancn/providers/workout_provider.dart';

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

  Widget buildTestApp(Widget child) {
    return MaterialApp(home: child);
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('AppEntryScreen routes to login when there is no session',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        AppEntryScreen(
          hasSessionOverride: () async => false,
          loginBuilder: () => const _StubScreen('Login Stub'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Login Stub'), findsOneWidget);
  });

  testWidgets('AppEntryScreen routes to login when session expires during sync',
      (tester) async {
    var callCount = 0;

    await tester.pumpWidget(
      buildTestApp(
        AppEntryScreen(
          hasSessionOverride: () async {
            callCount++;
            return callCount == 1;
          },
          syncProfileOverride: () async {},
          loginBuilder: () => const _StubScreen('Expired Session Stub'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Expired Session Stub'), findsOneWidget);
  });

  testWidgets(
      'AppEntryScreen routes to personal info when profile is incomplete',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'survey_completed': false,
    });

    await tester.pumpWidget(
      buildTestApp(
        AppEntryScreen(
          hasSessionOverride: () async => true,
          syncProfileOverride: () async {},
          personalInfoBuilder: () => const _StubScreen('Setup Stub'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Setup Stub'), findsOneWidget);
  });

  testWidgets(
      'AppEntryScreen routes to home when session and profile are ready',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'survey_completed': true,
      'age': 25,
      'gender': 'male',
    });

    await tester.pumpWidget(
      buildTestApp(
        AppEntryScreen(
          hasSessionOverride: () async => true,
          syncProfileOverride: () async {},
          homeBuilder: () => const _StubScreen('Home Stub'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Home Stub'), findsOneWidget);
  });

  testWidgets('AppRoot provides family and workout providers to descendants',
      (tester) async {
    await tester.pumpWidget(
      const AppRoot(
        childOverride: _ProviderProbe(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('providers-ready'), findsOneWidget);
  });
}

class _ProviderProbe extends StatelessWidget {
  const _ProviderProbe();

  @override
  Widget build(BuildContext context) {
    final familyProvider =
        Provider.of<FamilyMenuProvider>(context, listen: false);
    final workoutProvider =
        Provider.of<WorkoutProvider>(context, listen: false);

    return MaterialApp(
      home: Scaffold(
        body: Text(
          familyProvider.runtimeType == FamilyMenuProvider &&
                  workoutProvider.runtimeType == WorkoutProvider
              ? 'providers-ready'
              : 'providers-missing',
        ),
      ),
    );
  }
}
