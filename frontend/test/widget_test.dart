// The whole app starts and holds together, with a pretend server and pretend
// reminder and step plugins. Invented data only.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lars_app/main.dart';
import 'package:lars_app/services/app_language.dart';

import 'support/fake_server.dart';

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;

  Future<void> startApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    for (final plugin in const [
      MethodChannel('dexterous.com/flutter/local_notifications'),
      MethodChannel('flutter_health'),
    ]) {
      messenger.setMockMethodCallHandler(plugin, (_) async => null);
      addTearDown(() => messenger.setMockMethodCallHandler(plugin, null));
    }
    SharedPreferences.setMockInitialValues({
      'has_seen_health_disclosure': true,
    });
    appLanguage.value = const Locale('en');
    await tester.pumpWidget(const MyApp());
    await settle(tester);
  }

  testWidgets('starts logged out, with the login form', (tester) async {
    final server = FakeServer();
    await server.run(() async {
      await startApp(tester);
      expect(find.text('Log In'), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(TextField).first),
        isSemantics(label: 'Patient Code', isTextField: true),
      );
      expect(server.requests, isEmpty);
    });
  });

  testWidgets('logging in shows today\'s questionnaire, logging out hides it', (
    tester,
  ) async {
    final server = FakeServer();
    server.answers['updatePatientProfile'] = {'status': 'ok'};
    server.answers['getDiary'] = diaryOf(
      weekly: [
        {'date': daysAgo(1), 'total_score': 30},
      ],
    );
    await server.run(() async {
      await startApp(tester);
      await tester.enterText(find.byType(TextField).first, testCode);
      await tester.tap(find.byType(CheckboxListTile).first);
      await tester.tap(find.text('Log In'));
      await settle(tester);
      expect(find.text('Fill It Now'), findsOneWidget);
      await tester.tap(find.text('Diary').last);
      await settle(tester);
      expect(find.text('LARS: 30'), findsOneWidget);

      await tester.tap(find.text('Profile'));
      await settle(tester);
      expect(find.widgetWithText(TextField, testCode), findsOneWidget);
      await tester.tap(find.text('Logout'));
      await settle(tester);
      await tester.tap(find.text('Home'));
      await settle(tester);
      expect(find.text('Log In'), findsOneWidget);
      expect(find.text('Fill It Now'), findsNothing);
      await tester.tap(find.text('Diary'));
      await settle(tester);
      expect(find.text('LARS: 30'), findsNothing);
    });
  });
}
