import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:doancn/screens/setup/personal_info_screen.dart';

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

  testWidgets('PersonalInfoScreen shows validation message for incomplete form',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        PersonalInfoScreen(
          syncProfileOverride: () async {},
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Complete Setup'));
    await tester.tap(find.text('Complete Setup'));
    await tester.pumpAndSettle();

    expect(
      find.text('Vui lòng nhập đầy đủ và hợp lệ (bao gồm Tuổi và Giới tính)'),
      findsOneWidget,
    );
  });

  testWidgets('PersonalInfoScreen keeps complete setup button compact',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        PersonalInfoScreen(
          syncProfileOverride: () async {},
        ),
      ),
    );

    await tester.pumpAndSettle();

    final buttonFinder = find.text('Complete Setup');
    final buttonSize = tester.getSize(buttonFinder);

    expect(buttonSize.height, lessThan(80));
  });

  testWidgets('PersonalInfoScreen submits valid profile and routes to home',
      (tester) async {
    Map<String, dynamic>? capturedPayload;

    SharedPreferences.setMockInitialValues({
      'gender': 'male',
      'goal': 'maintain',
      'activity_level': 'frequent',
      'free_time': '30_to_60',
    });

    await tester.pumpWidget(
      buildTestApp(
        PersonalInfoScreen(
          syncProfileOverride: () async {},
          updateProfileOverride: (payload) async {
            capturedPayload = payload;
            return true;
          },
          homeBuilder: (_) => const _StubScreen('Home Stub'),
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), '25');
    await tester.enterText(find.byType(TextField).at(1), '70');
    await tester.enterText(find.byType(TextField).at(2), '175');

    await tester.ensureVisible(find.text('Complete Setup'));
    await tester.tap(find.text('Complete Setup'));
    await tester.pumpAndSettle();

    expect(find.text('Home Stub'), findsOneWidget);
    expect(capturedPayload?['age'], 25);
    expect(capturedPayload?['weight'], 70.0);
    expect(capturedPayload?['height'], 175.0);
    expect(capturedPayload?['gender'], 'male');
    expect(capturedPayload?['goal'], 'maintain');
    expect(capturedPayload?['activityLevel'], 'frequent');
    expect(capturedPayload?['freeTime'], '30_to_60');
    expect(capturedPayload?['surveyCompleted'], true);
  });
}
