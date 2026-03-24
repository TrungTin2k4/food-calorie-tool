import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:doancn/screens/auth/login_screen.dart';
import 'package:doancn/screens/home/personal_screen.dart';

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

  testWidgets('LoginScreen renders core auth UI', (tester) async {
    await tester.pumpWidget(
      buildTestApp(const LoginScreen(showBackgroundImage: false)),
    );

    expect(find.text('Greeni'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
  });

  testWidgets('LoginScreen navigates to register screen from footer',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        LoginScreen(
          showBackgroundImage: false,
          registerBuilder: (_) => const _StubScreen('Register Stub'),
        ),
      ),
    );

    await tester.ensureVisible(find.text('Create Account'));
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Register Stub'), findsOneWidget);
  });

  testWidgets('LoginScreen shows server error when login fails',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        LoginScreen(
          showBackgroundImage: false,
          loginRequest: (_, __) async => http.Response(
            '{"error":"Sai tài khoản hoặc mật khẩu"}',
            401,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField).at(0), 'tester@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'password123');
    await tester.ensureVisible(find.text('Sign In'));
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Sai tài khoản hoặc mật khẩu'), findsOneWidget);
  });

  testWidgets(
      'LoginScreen routes to home after successful login when survey is done',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'survey_completed': true,
    });

    await tester.pumpWidget(
      buildTestApp(
        LoginScreen(
          showBackgroundImage: false,
          syncProfileOverride: () async {},
          homeBuilder: (_) => const _StubScreen('Home Stub'),
          loginRequest: (_, __) async => http.Response(
            '{"token":"token-123","user":{"userId":"user-1","email":"tester@example.com","name":"Tester"}}',
            200,
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField).at(0), 'tester@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'password123');
    await tester.ensureVisible(find.text('Sign In'));
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Home Stub'), findsOneWidget);
  });

  testWidgets('PersonalScreen logout clears session and routes to login',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'authToken': 'token-123',
      'userId': 'user-1',
      'userEmail': 'tester@example.com',
      'goal': 'maintain',
      'meal_history_monday': 'cached-history',
    });

    await tester.pumpWidget(
      buildTestApp(
        const PersonalScreen(
          loginBuilder: _buildLoginStub,
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.logout_rounded));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();

    expect(find.text('Login Stub'), findsOneWidget);
    expect(prefs.getString('authToken'), isNull);
    expect(prefs.getString('userId'), isNull);
    expect(prefs.getString('goal'), isNull);
    expect(prefs.getString('meal_history_monday'), isNull);
  });
}

Widget _buildLoginStub() => const _StubScreen('Login Stub');
