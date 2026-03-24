import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:doancn/screens/home/admin_dashboard_screen.dart';

void main() {
  Widget buildTestApp(Widget child) {
    return MaterialApp(home: child);
  }

  testWidgets('AdminDashboardScreen renders admin tools and system endpoints',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(const AdminDashboardScreen()),
    );

    await tester.pumpAndSettle();

    expect(find.text('Admin CMS'), findsOneWidget);
    expect(find.text('Meal Management'), findsOneWidget);
    expect(find.text('Ingredient Management'), findsOneWidget);
    expect(find.text('Swagger Docs'), findsOneWidget);
    expect(find.text('OpenAPI JSON'), findsOneWidget);
    expect(find.text('Health Check'), findsOneWidget);
  });
}
