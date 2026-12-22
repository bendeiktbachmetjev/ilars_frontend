// The short messages at the bottom do not queue up: a new one takes the place
// of the last. Five taps on Submit do not hold "answer all questions" over the
// questions for half a minute, and a failure is not hidden behind the
// "Submitted successfully" before it. Invented data only.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lars_app/screens/dashboard/dashboard_screen.dart';
import 'package:lars_app/screens/dashboard/widgets/inline_login_form.dart';
import 'package:lars_app/screens/profile/profile_screen.dart';
import 'package:lars_app/screens/questionnaires/daily_questionnaire_screen.dart';
import 'package:lars_app/screens/questionnaires/eq5d5l_questionnaire_screen.dart';
import 'package:lars_app/screens/questionnaires/monthly_questionnaire_screen.dart';
import 'package:lars_app/screens/questionnaires/weekly_questionnaire_screen.dart';
import 'package:lars_app/services/diary.dart';

import 'support/fake_server.dart';

const answerAll = 'Please answer all questions';

void main() {
  late FakeServer server;
  setUp(() => server = FakeServer());

  for (final (name, screen, button, message) in [
    ('daily', const DailyQuestionnaireScreen(), 'Submit', answerAll),
    ('weekly', const WeeklyQuestionnaireScreen(), 'Submit', answerAll),
    ('monthly', const MonthlyQuestionnaireScreen(), 'Submit', answerAll),
    ('EQ-5D-5L', const Eq5d5lQuestionnaireScreen(), 'Submit', answerAll),
    (
      'login',
      Scaffold(body: InlineLoginForm(onLoginSuccess: () {})),
      'Log In',
      'Please enter your patient code',
    ),
    (
      'profile',
      const Scaffold(body: ProfileScreen()),
      'Save',
      'Please enter your patient code',
    ),
  ]) {
    testWidgets('$name: five taps show one message for a few seconds', (
      tester,
    ) async {
      await server.run(() async {
        await pumpHome(tester, screen, code: null);
        for (var i = 0; i < 5; i++) {
          await tester.tap(find.text(button));
          await tester.pump(const Duration(milliseconds: 400));
        }
        await settle(tester);
        expect(find.text(message), findsOneWidget);
        await tester.pump(const Duration(seconds: 4));
        await settle(tester);
        expect(find.text(message), findsNothing);
      });
    });
  }

  testWidgets('a failure right after a success is said at once', (
    tester,
  ) async {
    server.answers['getNextQuestionnaire'] = filled('weekly');
    server.answers['getTodayEntry'] = {
      'status': 'ok',
      'data': {
        'flatus_control': 1,
        'liquid_stool_leakage': 0,
        'bowel_frequency': 1,
        'repeat_bowel_opening': 1,
        'urgency_to_toilet': 0,
      },
    };
    server.answers['sendWeekly'] = {'status': 'ok', 'id': '1'};
    await server.run(() async {
      await pumpHome(tester, Scaffold(body: DashboardScreen(diary: Diary())));
      await tester.tap(find.text('Edit'));
      await settle(tester);
      await tester.tap(find.text('Submit'));
      await settle(tester);
      expect(find.text('Submitted successfully'), findsOneWidget);
      server.answers['getTodayEntry'] = offline();
      await tester.tap(find.text('Edit'));
      await settle(tester);
      expect(
        find.textContaining("Today's answers could not be opened"),
        findsOneWidget,
      );
    });
  });
}
