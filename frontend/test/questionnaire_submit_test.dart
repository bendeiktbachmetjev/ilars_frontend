// Sending a questionnaire: one tap or five, the answers go out once and only
// the form closes; when sending fails, the answers stay on screen and the
// patient reads a short message in their own language.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lars_app/screens/questionnaires/daily_questionnaire_screen.dart';
import 'package:lars_app/screens/questionnaires/eq5d5l_questionnaire_screen.dart';
import 'package:lars_app/screens/questionnaires/monthly_questionnaire_screen.dart';
import 'package:lars_app/screens/questionnaires/weekly_questionnaire_screen.dart';

import 'support/fake_server.dart';

final forms = <String, Widget>{
  'sendDaily': const DailyQuestionnaireScreen(
    initialData: {
      'stool_count': 3,
      'pads_used': 1,
      'urgency': 'Yes',
      'night_stools': 'No',
      'leakage': 'None',
      'incomplete_evacuation': 'No',
      'bloating': 4,
      'impact_score': 5,
      'activity_interfere': 6,
    },
  ),
  'sendWeekly': const WeeklyQuestionnaireScreen(
    initialData: {
      'flatus_control': 1,
      'liquid_stool_leakage': 0,
      'bowel_frequency': 1,
      'repeat_bowel_opening': 1,
      'urgency_to_toilet': 0,
    },
  ),
  'sendMonthly': const MonthlyQuestionnaireScreen(
    initialData: {
      'avoid_travel': 1,
      'avoid_social': 2,
      'embarrassed': 3,
      'worry_notice': 4,
      'depressed': 1,
      'control': 7,
      'satisfaction': 8,
    },
  ),
  'sendEq5d5l': const Eq5d5lQuestionnaireScreen(
    initialData: {
      'mobility': 0,
      'self_care': 1,
      'usual_activities': 2,
      'pain_discomfort': 1,
      'anxiety_depression': 0,
      'health_vas': 70,
    },
  ),
};

/// A page with one button that opens [form], like the dashboard does.
Future<void> open(
  WidgetTester tester,
  Widget form, {
  Locale locale = const Locale('en'),
}) async {
  await pumpHome(
    tester,
    Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => form)),
          child: const Text('HOME'),
        ),
      ),
    ),
    locale: locale,
  );
  await tester.tap(find.text('HOME'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the scales say what their ends mean', (tester) async {
    await pumpHome(tester, const MonthlyQuestionnaireScreen());
    for (var i = 0; i < 5; i++) {
      // each word under its number
      final low = tester.getRect(find.text('not at all').at(i));
      final high = tester.getRect(find.text('very much').at(i));
      final one = tester.getRect(find.text('1').at(i));
      final four = tester.getRect(find.text('4').at(i));
      expect(low.top, greaterThan(one.bottom));
      expect(low.left, lessThan(one.left));
      expect(high.top, greaterThan(four.bottom));
      expect(high.right, greaterThan(four.right));
    }
    expect(find.text('0 – not at all'), findsOneWidget);
    expect(find.text('10 – completely'), findsOneWidget);
    expect(find.text('0 – very dissatisfied'), findsOneWidget);
    expect(find.text('10 – very satisfied'), findsOneWidget);
    await pumpHome(tester, const DailyQuestionnaireScreen());
    expect(find.text('0 – none'), findsNWidgets(3));
    expect(find.text('10 – worst'), findsNWidgets(3));
  });

  testWidgets('an answer cannot change while the answers are being sent', (
    tester,
  ) async {
    final server = FakeServer();
    final answer = Completer<Object>();
    server.answers['sendWeekly'] = answer.future;
    await server.run(() async {
      await open(tester, forms['sendWeekly']!);
      await tester.tap(find.text('Submit'));
      await tester.pump();
      await tester.tap(find.text('No, never').first, warnIfMissed: false);
      answer.complete(offline());
      await settle(tester);
      server.answers['sendWeekly'] = {'status': 'ok', 'id': '1'};
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();
      final sent = [for (final r in server.to('sendWeekly')) r.body];
      expect(sent, hasLength(2));
      expect(sent.last, sent.first);
    });
  });

  for (final MapEntry(key: path, value: form) in forms.entries) {
    testWidgets(
      '$path: tapping Submit again while it is sending does nothing',
      (tester) async {
        final server = FakeServer();
        final answer = Completer<Object>();
        server.answers[path] = answer.future;
        await server.run(() async {
          await open(tester, form);
          final button = tester.getCenter(find.text('Submit'));
          await tester.tapAt(button);
          await tester.pump();
          await tester.pump();
          await tester.tapAt(button);
          await tester.pump();
          expect(server.to(path), hasLength(1));

          answer.complete({'status': 'ok', 'id': '1'});
          await tester.pump();
          await tester.pump();
          // the form is closing: a third tap must not send or close anything
          await tester.tapAt(button);
          await tester.pumpAndSettle();
          expect(server.to(path), hasLength(1));
          expect(find.byType(form.runtimeType), findsNothing);
          expect(find.text('HOME').hitTestable(), findsOneWidget);
        });
      },
    );

    testWidgets('$path: no connection keeps the form and the answers', (
      tester,
    ) async {
      final server = FakeServer()..answers[path] = offline();
      await server.run(() async {
        await open(tester, form, locale: const Locale('ru'));
        await tester.tap(find.text('Отправить'));
        await settle(tester);
        expect(find.byType(form.runtimeType), findsOneWidget);
        expect(find.textContaining('Ответы не отправлены'), findsOneWidget);
        expect(find.textContaining('Нет связи'), findsOneWidget);
        expectNoTechnicalText(tester);

        // the same answers go out on the next try
        server.answers[path] = {'status': 'ok', 'id': '1'};
        await tester.tap(find.text('Отправить'));
        await tester.pumpAndSettle();
        expect(server.to(path), hasLength(2));
        expect(server.to(path).last.body, server.to(path).first.body);
        expect(find.text('HOME').hitTestable(), findsOneWidget);
      });
    });

    testWidgets(
      '$path: leaving the form while it is sending closes only the form',
      (tester) async {
        final server = FakeServer();
        final answer = Completer<Object>();
        server.answers[path] = answer.future;
        await server.run(() async {
          await open(tester, form);
          await tester.tap(find.text('Submit'));
          await tester.pump();
          await tester.pageBack();
          await tester.pump();
          await tester.pump(
            const Duration(milliseconds: 50),
          ); // still sliding out
          answer.complete({'status': 'ok', 'id': '1'});
          await tester.pump();
          await tester.pumpAndSettle();
          expect(find.text('HOME').hitTestable(), findsOneWidget);
        });
      },
    );
  }
}
