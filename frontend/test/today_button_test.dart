// The button of today's questionnaire is always in reach of the thumb: at the
// bottom of Home, right above the tabs, however small the phone is. Nothing
// of the page is lost behind it. Invented data only.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lars_app/main.dart';
import 'package:lars_app/widgets/lars_line_chart.dart';

import 'support/fake_server.dart';

void main() {
  late FakeServer server;
  setUp(() {
    server = FakeServer();
    server.answers['getLarsData'] = {
      'status': 'ok',
      'data': [
        {'date': DateTime.now().toIso8601String(), 'score': 21},
      ],
    };
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final plugin in const [
      MethodChannel('dexterous.com/flutter/local_notifications'),
      MethodChannel('flutter_health'),
    ]) {
      messenger.setMockMethodCallHandler(plugin, (_) async => null);
      addTearDown(() => messenger.setMockMethodCallHandler(plugin, null));
    }
    SharedPreferences.setMockInitialValues({
      'patient_code': testCode,
      'has_seen_health_disclosure': true,
    });
  });

  Future<void> startApp(WidgetTester tester, Size phone) async {
    tester.view.physicalSize = phone;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MyApp());
    await settle(tester);
  }

  Rect button(WidgetTester tester, String label) =>
      tester.getRect(find.widgetWithText(FilledButton, label).hitTestable());

  Rect tab(WidgetTester tester) =>
      tester.getRect(find.widgetWithText(InkWell, 'Home'));

  for (final phone in const [
    Size(393, 852),
    Size(320, 568),
    Size(568, 320), // the small one held sideways
  ]) {
    testWidgets('$phone: the page scrolls, the button stays', (tester) async {
      await server.run(() async {
        await startApp(tester, phone);
        final place = button(tester, 'Fill It Now');
        expect(tab(tester).top - place.bottom, inInclusiveRange(0, 16));

        await tester.drag(
          find.text('Daily Questionnaire'),
          const Offset(0, -2000),
        );
        await settle(tester);
        expect(button(tester, 'Fill It Now'), place);
        expect(
          tester.getRect(find.byType(LarsLineChart)).bottom,
          lessThanOrEqualTo(place.top),
        );
      });
    });
  }

  testWidgets('without a connection Retry is in the same place', (
    tester,
  ) async {
    await server.run(() async {
      server.answers['getNextQuestionnaire'] = offline();
      await startApp(tester, const Size(393, 852));
      final retry = button(tester, 'Retry');
      server.answers['getNextQuestionnaire'] = due('weekly');
      await tester.tapAt(retry.center);
      await settle(tester);
      expect(button(tester, 'Fill It Now'), retry);
    });
  });

  testWidgets('a message from another tab does not cover it', (tester) async {
    await server.run(() async {
      await startApp(tester, const Size(393, 852));
      await tester.tap(find.text('Profile'));
      await settle(tester);
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(find.text('Patient code saved'), findsOneWidget);
      await tester.tap(find.text('Home'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Fill It Now').hitTestable(), findsOneWidget);
    });
  });
}
