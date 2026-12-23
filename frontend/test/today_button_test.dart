// The button of today's questionnaire is always in reach of the thumb: at the
// bottom of Home, right above the tabs, however small the phone is. It fills
// in the questionnaire, then says that it is filled, and never moves. Nothing
// of the page is lost behind it. Invented data only.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lars_app/main.dart';
import 'package:lars_app/screens/dashboard/widgets/week_section.dart';
import 'package:lars_app/services/app_language.dart';

import 'support/fake_server.dart';

void main() {
  late FakeServer server;
  setUp(() {
    appLanguage.value = const Locale('en');
    server = FakeServer();
    server.answers['getDiary'] = diaryOf(
      daily: [
        {'date': daysAgo(1), 'stool_count': 3, 'night_stools': 'No'},
      ],
      steps: [
        {'date': daysAgo(1), 'step_count': 5000},
      ],
    );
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

  Future<void> answerWeekly(WidgetTester tester) async {
    for (final answer in ['No, never', 'Less than once per day (24 hours)']) {
      for (var i = 0; i < find.text(answer).evaluate().length; i++) {
        await tester.ensureVisible(find.text(answer).at(i));
        await tester.pump();
        await tester.tap(find.text(answer).at(i));
      }
    }
    await tester.pump();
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
          tester.getRect(find.byType(WeekSection)).bottom,
          lessThanOrEqualTo(place.top),
        );
      });
    });
  }

  for (final (phone, textScale) in const [
    (Size(393, 852), 1.0),
    (Size(320, 568), 2.0),
  ]) {
    testWidgets('$phone, text x$textScale: one place for every state', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await server.run(() async {
        final loading = Completer<Object>();
        final places = <Rect>{};
        for (final answer in <Object>[
          loading.future,
          offline(),
          due('daily'),
          filled('daily'),
          {...filled('daily'), 'today_filled_type': null},
        ]) {
          server.answers['getNextQuestionnaire'] = answer;
          await tester.pumpWidget(const SizedBox());
          await startApp(tester, phone);
          places.add(tester.getRect(find.byType(FilledButton).hitTestable()));
        }
        expect(places, hasLength(1));
        loading.complete(due('daily'));
        await settle(tester);
      });
    });
  }

  testWidgets('once the answers are sent it says so, and nothing moves', (
    tester,
  ) async {
    await server.run(() async {
      server.answers['getNextQuestionnaire'] = due('weekly');
      server.answers['sendWeekly'] = {'status': 'ok', 'id': '1'};
      await startApp(tester, const Size(393, 852));
      final place = button(tester, 'Fill It Now');
      final week = tester.getRect(find.byType(WeekSection));
      await tester.tapAt(place.center);
      await settle(tester);
      await answerWeekly(tester);
      server.answers['getNextQuestionnaire'] = filled('weekly');
      final submit = tester.getCenter(find.text('Submit'));
      await tester.tapAt(submit);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      // Taps too many, while the form is sliding away: one on Submit, which
      // had the tabs under it, and one on the button that comes into view.
      await tester.tapAt(submit);
      await tester.tapAt(place.center);
      // It changes only once the patient can see it.
      expect(find.text('Already filled in'), findsNothing);
      await settle(tester);

      expect(button(tester, 'Already filled in'), place);
      expect(tester.getRect(find.byType(WeekSection)), week);
      expect(find.byType(SnackBar), findsNothing);
      expect(server.to('getTodayEntry'), isEmpty);
      expect(
        tester.getSemantics(find.byType(FilledButton)),
        isSemantics(
          label: 'Already filled in\nEdit',
          isButton: true,
          hasTapAction: true,
          isLiveRegion: true,
        ),
      );
    });
  });

  testWidgets('it says so too when the form was left while sending', (
    tester,
  ) async {
    await server.run(() async {
      final sending = Completer<Object>();
      server.answers['getNextQuestionnaire'] = due('weekly');
      server.answers['sendWeekly'] = sending.future;
      await startApp(tester, const Size(393, 852));
      await tester.tap(find.text('Fill It Now'));
      await settle(tester);
      await answerWeekly(tester);
      await tester.tap(find.text('Submit'));
      await tester.pump();
      await tester.pageBack();
      await settle(tester);
      expect(find.text('Fill It Now'), findsOneWidget);
      server.answers['getNextQuestionnaire'] = filled('weekly');
      sending.complete({'status': 'ok', 'id': '1'});
      await settle(tester);
      expect(find.text('Already filled in'), findsOneWidget);
    });
  });

  testWidgets('without a connection Retry is in the same place', (
    tester,
  ) async {
    await server.run(() async {
      server.answers['getNextQuestionnaire'] = offline();
      await startApp(tester, const Size(393, 852));
      final retry = button(tester, 'Retry');
      final week = tester.getRect(find.byType(WeekSection));

      // The words stay while it is trying, so the page under them stays too.
      final slow = Completer<Object>();
      server.answers['getNextQuestionnaire'] = slow.future;
      await tester.tapAt(retry.center);
      await settle(tester);
      expect(find.text('Retry'), findsNothing);
      expect(find.textContaining('No connection'), findsOneWidget);
      expect(tester.getRect(find.byType(WeekSection)), week);
      slow.complete(offline());
      await settle(tester);
      expect(button(tester, 'Retry'), retry);

      server.answers['getNextQuestionnaire'] = due('weekly');
      await tester.tapAt(retry.center);
      await settle(tester);
      expect(button(tester, 'Fill It Now'), retry);
      expect(find.textContaining('No connection'), findsNothing);
    });
  });

  testWidgets('a message of Home floats above it', (tester) async {
    await server.run(() async {
      server.answers['getNextQuestionnaire'] = filled('weekly');
      server.answers['getTodayEntry'] = offline();
      await startApp(tester, const Size(393, 852));
      await tester.tap(find.text('Edit'));
      await settle(tester);
      final message = find.textContaining(
        "Today's answers could not be opened",
      );
      expect(
        tester.getRect(message).bottom,
        lessThan(button(tester, 'Already filled in').top),
      );
    });
  });

  testWidgets('what a form had to say does not cover it', (tester) async {
    await server.run(() async {
      await startApp(tester, const Size(393, 852));
      await tester.tap(find.text('Fill It Now'));
      await settle(tester);
      await tester.tap(find.text('Submit'));
      await settle(tester);
      expect(find.text('Please answer all questions'), findsOneWidget);
      await tester.pageBack();
      await settle(tester);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('Fill It Now').hitTestable(), findsOneWidget);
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
