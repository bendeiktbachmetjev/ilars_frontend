// The dashboard shows today's questionnaire of today's patient: it refreshes
// when the app comes back and when the day changes, an older answer never
// replaces a newer one, and saved answers are never opened as an empty form.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lars_app/screens/dashboard/dashboard_screen.dart';
import 'package:lars_app/screens/questionnaires/daily_questionnaire_screen.dart';
import 'package:lars_app/screens/questionnaires/weekly_questionnaire_screen.dart';
import 'package:lars_app/services/diary.dart';
import 'package:lars_app/services/phone_date.dart';

import 'support/fake_server.dart';

const weeklyAnswers = {
  'flatus_control': 1,
  'liquid_stool_leakage': 0,
  'bowel_frequency': 1,
  'repeat_bowel_opening': 1,
  'urgency_to_toilet': 0,
};

void main() {
  late FakeServer server;
  final dashboard = GlobalKey<DashboardScreenState>();

  setUp(() {
    server = FakeServer();
    phoneClock = () => DateTime(2026, 3, 8, 12);
  });
  tearDown(() => phoneClock = DateTime.now);

  Future<void> show(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    String? code = testCode,
  }) => pumpHome(
    tester,
    Scaffold(
      body: DashboardScreen(key: dashboard, diary: Diary()),
    ),
    locale: locale,
    code: code,
  );

  Future<void> leaveAndComeBack(WidgetTester tester) async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await settle(tester);
  }

  testWidgets('coming back to the app refreshes the card', (tester) async {
    await server.run(() async {
      await show(tester);
      expect(find.text('Fill It Now'), findsOneWidget);
      server.answers['getNextQuestionnaire'] = filled(
        'daily',
      ); // on the website
      final diaries = server.to('getDiary').length;
      await leaveAndComeBack(tester);
      expect(find.text('Fill It Now'), findsNothing);
      expect(find.text('Edit'), findsOneWidget);
      expect(server.to('getDiary').length, diaries + 1);
    });
  });

  testWidgets('a failed refresh keeps what is on screen', (tester) async {
    await server.run(() async {
      await show(tester);
      server.answers['getNextQuestionnaire'] = offline();
      await leaveAndComeBack(tester);
      expect(server.to('getNextQuestionnaire'), hasLength(2));
      expect(find.text('Fill It Now'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline_rounded), findsNothing);
    });
  });

  testWidgets('a typed code survives a look into another app', (tester) async {
    await server.run(() async {
      await show(tester, code: null);
      await tester.enterText(find.byType(TextField).first, 'TEST-00');
      await leaveAndComeBack(tester);
      expect(find.text('TEST-00'), findsOneWidget);
    });
  });

  testWidgets('midnight brings the new day\'s questionnaire', (tester) async {
    await server.run(() async {
      phoneClock = () => DateTime(2026, 3, 8, 23, 59, 30);
      server.answers['getNextQuestionnaire'] = filled('weekly');
      server.answers['getDiary'] = diaryOf(
        weekly: [
          {'date': '2026-03-08', 'total_score': 20},
        ],
      );
      await show(tester);
      expect(find.text('Edit'), findsOneWidget);
      phoneClock = () => DateTime(2026, 3, 9, 0, 0, 1);
      server.answers['getNextQuestionnaire'] = due('daily');
      await tester.pump(const Duration(seconds: 30));
      await settle(tester);
      expect(find.text('Edit'), findsNothing);
      expect(find.text('Fill It Now'), findsOneWidget);
      for (final path in ['getNextQuestionnaire', 'getDiary']) {
        expect(server.to(path).last.headers['X-Local-Date'], '2026-03-09');
      }
      for (final day in [
        'Sunday, March 8, Already filled in',
        'Monday, March 9, No answers on this day',
      ]) {
        expect(find.bySemanticsLabel(day), findsOneWidget);
      }
    });
  });

  testWidgets('yesterday\'s "Completed" does not open yesterday\'s type', (
    tester,
  ) async {
    await server.run(() async {
      server.answers['getNextQuestionnaire'] = filled('weekly');
      server.answers['getTodayEntry'] = {'status': 'ok', 'data': null};
      await show(tester);
      phoneClock = () => DateTime(2026, 3, 9, 8);
      server.answers['getNextQuestionnaire'] = due('daily');
      await tester.tap(find.text('Edit'));
      await settle(tester);
      expect(find.byType(WeeklyQuestionnaireScreen), findsNothing);
      expect(server.to('getTodayEntry'), isEmpty);
      expect(find.text('Fill It Now'), findsOneWidget);
    });
  });

  testWidgets('yesterday\'s "Fill it now" loads today\'s card first', (
    tester,
  ) async {
    await server.run(() async {
      server.answers['getNextQuestionnaire'] = due('weekly');
      await show(tester);
      phoneClock = () => DateTime(2026, 3, 9, 8);
      server.answers['getNextQuestionnaire'] = due('daily');
      await tester.tap(find.text('Fill It Now'));
      await settle(tester);
      expect(find.byType(WeeklyQuestionnaireScreen), findsNothing);
      expect(find.text('Daily Questionnaire'), findsOneWidget);
    });
  });

  testWidgets('no connection on a new day does not show the old day', (
    tester,
  ) async {
    await server.run(() async {
      server.answers['getNextQuestionnaire'] = filled('weekly');
      await show(tester);
      phoneClock = () => DateTime(2026, 3, 9, 8);
      server.answers['getNextQuestionnaire'] = offline();
      await leaveAndComeBack(tester);
      expect(find.text('Edit'), findsNothing);
      expect(find.textContaining('No connection'), findsWidgets);
    });
  });

  testWidgets('of two loads the newest wins', (tester) async {
    await server.run(() async {
      final slow = Completer<Object>();
      server.answers['getNextQuestionnaire'] = slow.future;
      await show(tester);
      server.answers['getNextQuestionnaire'] = filled('daily');
      unawaited(dashboard.currentState!.refreshAllData());
      await settle(tester);
      expect(find.text('Edit'), findsOneWidget);
      slow.complete(due('daily')); // asked before the diary was filled
      await settle(tester);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Fill It Now'), findsNothing);
    });
  });

  testWidgets('an answer after the dashboard is gone does no harm', (
    tester,
  ) async {
    await server.run(() async {
      final slow = Completer<Object>();
      server.answers['getNextQuestionnaire'] = slow.future;
      await show(tester);
      unawaited(dashboard.currentState!.refreshAllData());
      await tester.pumpWidget(const SizedBox());
      slow.complete(due('daily'));
      await settle(tester);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a first load without connection: short words, then recovery', (
    tester,
  ) async {
    await server.run(() async {
      server.answers['getNextQuestionnaire'] = offline();
      await show(tester, locale: const Locale('ru'));
      expect(find.textContaining('Нет связи'), findsWidgets);
      expectNoTechnicalText(tester);
      server.answers['getNextQuestionnaire'] = due('daily');
      await dashboard.currentState!.refreshAllData();
      await settle(tester);
      expect(find.text('Заполнить сейчас'), findsOneWidget);
    });
  });

  group('editing today\'s answers', () {
    setUp(() => server.answers['getNextQuestionnaire'] = filled('weekly'));

    testWidgets('opens the form with the saved answers', (tester) async {
      server.answers['getTodayEntry'] = {'status': 'ok', 'data': weeklyAnswers};
      await server.run(() async {
        await show(tester);
        await tester.tap(find.text('Edit'));
        await settle(tester);
        final form = tester.widget<WeeklyQuestionnaireScreen>(
          find.byType(WeeklyQuestionnaireScreen),
        );
        expect(form.initialData, weeklyAnswers);
      });
    });

    for (final (why, answer) in [
      ('no connection', offline() as Object),
      ('the server has no such answers', {'status': 'ok', 'data': null}),
    ]) {
      testWidgets('$why: a message, never an empty form', (tester) async {
        server.answers['getTodayEntry'] = answer;
        await server.run(() async {
          await show(tester, locale: const Locale('ru'));
          await tester.tap(find.text('Изменить'));
          await settle(tester);
          expect(find.byType(WeeklyQuestionnaireScreen), findsNothing);
          expect(
            find.textContaining('Не удалось открыть ответы за сегодня'),
            findsOneWidget,
          );
          expectNoTechnicalText(tester);
          expect(find.text('Изменить'), findsOneWidget);
        });
      });
    }

    testWidgets('two quick taps open one form', (tester) async {
      final slow = Completer<Object>();
      server.answers['getTodayEntry'] = slow.future;
      await server.run(() async {
        await show(tester);
        final button = tester.getCenter(find.text('Edit'));
        await tester.tapAt(button);
        await tester.pump();
        await tester.tapAt(button);
        await tester.pump();
        // the button stays and shows that something is going on
        expect(find.text('Already filled in'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        slow.complete({'status': 'ok', 'data': weeklyAnswers});
        await settle(tester);
        expect(server.to('getTodayEntry'), hasLength(1));
        expect(
          find.byType(WeeklyQuestionnaireScreen, skipOffstage: false),
          findsOneWidget,
        );
      });
    });
  });

  testWidgets('sent answers show as completed even if the refresh fails', (
    tester,
  ) async {
    await server.run(() async {
      server.answers['getNextQuestionnaire'] = due('weekly');
      server.answers['sendWeekly'] = {'status': 'ok', 'id': '1'};
      var told = 0;
      await pumpHome(
        tester,
        Scaffold(
          body: DashboardScreen(
            diary: Diary(),
            onQuestionnaireSubmitted: () => told++,
          ),
        ),
      );
      await tester.tap(find.text('Fill It Now'));
      await tester.pumpAndSettle();
      for (final answer in ['No, never', 'Less than once per day (24 hours)']) {
        for (final option in tester.widgetList(find.text(answer)).toList()) {
          await tester.tap(find.byWidget(option));
        }
      }
      await tester.pump();
      server.answers['getNextQuestionnaire'] = offline();
      server.answers['getDiary'] = offline();
      expect(find.text('LARS'), findsNothing);
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();
      expect(find.text('Fill It Now'), findsNothing);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('LARS'), findsOneWidget); // on today's circle
      expect(server.to('getDiary'), hasLength(2));
      expect(told, 1);
    });
  });

  testWidgets('leaving a form without sending keeps the card', (tester) async {
    await server.run(() async {
      await show(tester);
      await tester.tap(find.text('Fill It Now'));
      await tester.pumpAndSettle();
      expect(find.byType(DailyQuestionnaireScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Fill It Now'), findsOneWidget);
    });
  });
}
