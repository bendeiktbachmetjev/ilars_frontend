// The diary belongs to one patient: the newest answer of the server is the one
// shown, a failed refresh does not wipe a diary that is there but is told, what
// was just sent is never denied, and another patient never sees any of it.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lars_app/screens/diary/diary_screen.dart';
import 'package:lars_app/services/diary.dart';

import 'support/fake_server.dart';

/// A diary with one weekly questionnaire, filled in yesterday.
Map<String, dynamic> lars(int total) => diaryOf(
  weekly: [
    {'date': daysAgo(1), 'total_score': total},
  ],
);

void main() {
  late FakeServer server;
  late Diary diary;
  setUp(() {
    server = FakeServer();
    diary = Diary();
  });

  Future<void> show(
    WidgetTester tester, {
    String? code = testCode,
    Locale locale = const Locale('en'),
  }) async {
    await pumpHome(
      tester,
      DiaryScreen(diary: diary),
      code: code,
      locale: locale,
    );
    unawaited(diary.refresh());
    await settle(tester);
  }

  testWidgets('the newest answer is the one shown', (tester) async {
    await server.run(() async {
      final slow = Completer<Object>();
      server.answers['getDiary'] = slow.future;
      await show(tester);
      server.answers['getDiary'] = lars(30);
      await diary.refresh();
      await settle(tester);
      expect(find.text('LARS: 30'), findsOneWidget);
      slow.complete(lars(10));
      await settle(tester);
      expect(find.text('LARS: 30'), findsOneWidget);
    });
  });

  testWidgets('a failed refresh keeps the diary and says that it failed', (
    tester,
  ) async {
    server.answers['getDiary'] = lars(30);
    await server.run(() async {
      await show(tester);
      expect(find.text('Retry'), findsNothing);
      server.answers['getDiary'] = offline();
      await diary.refresh();
      await settle(tester);
      expect(find.text('LARS: 30'), findsOneWidget);
      expect(find.textContaining('No connection'), findsOneWidget);

      server.answers['getDiary'] = lars(28);
      await tester.tap(find.text('Retry'));
      await settle(tester);
      expect(find.text('LARS: 28'), findsOneWidget);
      expect(find.textContaining('No connection'), findsNothing);
    });
  });

  testWidgets('what was just sent is there before its answers are', (
    tester,
  ) async {
    final names = {
      'daily': 'Daily Questionnaire',
      'weekly': 'Weekly Questionnaire (LARS)',
      'monthly': 'Monthly Questionnaire',
      'eq5d5l': 'Quality of Life Questionnaire (EQ-5D-5L)',
    };
    await server.run(() async {
      for (final MapEntry(key: type, value: name) in names.entries) {
        // The first questionnaire ever, while the connection is lost.
        server.answers['getDiary'] = diaryOf();
        diary = Diary();
        await show(tester);
        server.answers['getDiary'] = offline();
        await diary.addToday(type);
        await settle(tester);
        expect(find.text(name), findsOneWidget);
        expect(find.textContaining('No answers'), findsNothing);
        expect(find.textContaining('will appear here'), findsNothing);
        expect(find.textContaining('No connection'), findsOneWidget);
      }
    });
  });

  testWidgets('answers that were corrected do not stand there any more', (
    tester,
  ) async {
    Map<String, dynamic> today(int stools, int total) => diaryOf(
      daily: [
        {'date': daysAgo(0), 'stool_count': stools},
      ],
      weekly: [
        {'date': daysAgo(0), 'total_score': total},
      ],
    );
    server.answers['getDiary'] = today(3, 30);
    await server.run(() async {
      await show(tester);
      expect(find.text('Stool: 3'), findsOneWidget);
      expect(find.text('LARS: 30'), findsOneWidget);

      final slow = Completer<Object>();
      server.answers['getDiary'] = slow.future;
      unawaited(diary.addToday('daily'));
      unawaited(diary.addToday('weekly'));
      await settle(tester);
      expect(find.text('Stool: 3'), findsNothing);
      expect(find.text('LARS: 30'), findsNothing);
      slow.complete(today(4, 28));
      await settle(tester);
      expect(find.text('Stool: 4'), findsOneWidget);
      expect(find.text('LARS: 28'), findsOneWidget);
    });
  });

  testWidgets('a diary that cannot be loaded: short words and a retry', (
    tester,
  ) async {
    server.answers['getDiary'] = offline();
    await server.run(() async {
      await show(tester, locale: const Locale('lt'));
      expect(find.textContaining('Nėra ryšio'), findsOneWidget);
      expectNoTechnicalText(tester);

      final slow = Completer<Object>();
      server.answers['getDiary'] = slow.future;
      await tester.tap(find.text('Bandyti dar kartą'));
      await settle(tester);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      slow.complete(lars(30));
      await settle(tester);
      expect(find.text('LARS: 30'), findsOneWidget);
    });
  });

  testWidgets('an answer that makes no sense is a failure like any other', (
    tester,
  ) async {
    server.answers['getDiary'] = {'status': 'ok'};
    await server.run(() async {
      await show(tester);
      expect(find.text('Retry'), findsOneWidget);
      expectNoTechnicalText(tester);
    });
  });

  testWidgets('another patient never sees the diary of the one before', (
    tester,
  ) async {
    server.answers['getDiary'] = lars(30);
    await server.run(() async {
      await show(tester);
      diary.choose(DateTime.utc(2020));
      SharedPreferences.setMockInitialValues({'patient_code': 'TEST-0002'});
      final slow = Completer<Object>();
      server.answers['getDiary'] = slow.future;
      unawaited(diary.refresh());
      await settle(tester);
      expect(find.text('LARS: 30'), findsNothing); // also while this one loads
      expect(diary.chosenDay, isNull);
      slow.complete(offline());
      await settle(tester);
      expect(find.text('LARS: 30'), findsNothing);
      expect(server.to('getDiary').last.headers['X-Patient-Code'], 'TEST-0002');
    });
  });

  testWidgets('after a logout nothing is shown or asked', (tester) async {
    server.answers['getDiary'] = lars(30);
    await server.run(() async {
      await show(tester);
      SharedPreferences.setMockInitialValues({});
      await diary.refresh();
      await settle(tester);
      expect(find.text('LARS: 30'), findsNothing);
      expect(
        find.text('Please set your patient code in Profile'),
        findsOneWidget,
      );
      expect(server.to('getDiary'), hasLength(1));
    });
  });

  testWidgets('the chosen day stays until a questionnaire is sent', (
    tester,
  ) async {
    server.answers['getDiary'] = lars(30);
    await server.run(() async {
      await show(tester);
      await tester.tap(find.byTooltip('Previous day'));
      await diary.refresh();
      await settle(tester);
      expect(find.text('LARS: 30'), findsNothing);

      final slow = Completer<Object>();
      server.answers['getDiary'] = slow.future;
      unawaited(diary.addToday('daily'));
      await settle(tester);
      expect(find.text('Daily Questionnaire'), findsOneWidget);

      // A day chosen while the answers are on their way is not taken away.
      await tester.tap(find.byTooltip('Previous day'));
      slow.complete(
        diaryOf(
          daily: [
            {'date': daysAgo(0), 'stool_count': 4},
          ],
          weekly: [
            {'date': daysAgo(1), 'total_score': 30},
          ],
        ),
      );
      await settle(tester);
      expect(find.text('LARS: 30'), findsOneWidget);
      await tester.tap(find.byTooltip('Next day'));
      await settle(tester);
      expect(find.text('Stool: 4'), findsOneWidget);
    });
  });

  testWidgets('an answer after the app is closed does no harm', (tester) async {
    final slow = Completer<Object>();
    server.answers['getDiary'] = slow.future;
    await server.run(() async {
      await show(tester);
      await tester.pumpWidget(const SizedBox());
      diary.dispose();
      slow.complete(lars(30));
      await settle(tester);
      expect(tester.takeException(), isNull);
    });
  });
}
