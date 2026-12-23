// "My week" on Home repeats the patient's own answers of the last seven days:
// which days are filled in, and the numbers of the week. A tap on a day opens
// the diary there.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lars_app/main.dart';
import 'package:lars_app/screens/dashboard/widgets/week_section.dart';
import 'package:lars_app/screens/diary/widgets/day_card.dart';
import 'package:lars_app/services/app_language.dart';
import 'package:lars_app/services/diary.dart';
import 'package:lars_app/services/phone_date.dart';

import 'support/fake_server.dart';

Map<String, dynamic> daily(int ago, int? stools, String night) => {
  'date': daysAgo(ago),
  'stool_count': stools,
  'night_stools': night,
};

Map<String, dynamic> steps(int ago, int count) => {
  'date': daysAgo(ago),
  'step_count': count,
};

void main() {
  late FakeServer server;
  setUp(() {
    server = FakeServer();
    phoneClock = () => DateTime(2026, 12, 22, 19); // a Tuesday
  });
  tearDown(() => phoneClock = DateTime.now);

  Future<Diary> show(
    WidgetTester tester,
    Object answer, {
    Locale locale = const Locale('en'),
    bool homeFailed = false,
  }) async {
    server.answers['getDiary'] = answer;
    final diary = Diary();
    await server.run(() async {
      await pumpHome(
        tester,
        Scaffold(
          body: WeekSection(
            diary: diary,
            homeFailed: homeFailed,
            onOpenDiary: ([_]) {},
          ),
        ),
        locale: locale,
      );
      unawaited(diary.refresh());
      await settle(tester);
    });
    return diary;
  }

  /// What a line of the week says after its name.
  String? line(WidgetTester tester, String name) {
    final row = find.ancestor(of: find.text(name), matching: find.byType(Wrap));
    if (row.evaluate().isEmpty) return null;
    return tester
        .widgetList<RichText>(
          find.descendant(of: row, matching: find.byType(RichText)),
        )
        .last
        .text
        .toPlainText();
  }

  testWidgets('marks the days that are filled in', (tester) async {
    await show(
      tester,
      diaryOf(
        daily: [daily(7, 9, 'Yes'), daily(6, 3, 'No'), daily(2, 4, 'No')],
        weekly: [
          {'date': daysAgo(1), 'total_score': 24},
        ],
        eq5d5l: [
          {'date': daysAgo(3)},
        ],
      ),
    );
    for (final (day, isFilled) in [
      ('Wednesday, December 16', true),
      ('Thursday, December 17', false),
      ('Friday, December 18', false),
      ('Saturday, December 19', true),
      ('Sunday, December 20', true),
      ('Monday, December 21', true),
      ('Tuesday, December 22', false),
    ]) {
      final state = isFilled ? 'Already filled in' : 'No answers on this day';
      expect(find.bySemanticsLabel('$day, $state'), findsOneWidget);
    }
    expect(find.byIcon(Icons.check_rounded), findsNWidgets(3));
    expect(find.text('LARS'), findsOneWidget);
    for (final day in ['17', '18', '22']) {
      expect(find.text(day), findsOneWidget);
    }
  });

  testWidgets('sums up only these seven days, without today\'s missing ones', (
    tester,
  ) async {
    await show(
      tester,
      diaryOf(
        daily: [
          daily(7, 12, 'Yes'), // a week ago: not in it
          daily(6, 3, 'No'),
          daily(5, 5, 'Yes'),
          daily(4, null, 'No'),
          daily(1, 4, 'No'),
        ],
        steps: [steps(7, 20000), steps(6, 6000), steps(1, 7110)],
      ),
    );
    expect(line(tester, 'Stool'), '3–5 times a day');
    expect(line(tester, 'Nights without stool'), '3 of 4');
    expect(line(tester, 'Steps'), '6,600 a day');
  });

  testWidgets('one number when every day had the same, few steps to the ten', (
    tester,
  ) async {
    await show(
      tester,
      diaryOf(daily: [daily(1, 1, 'Yes')], steps: [steps(1, 847)]),
    );
    expect(line(tester, 'Stool'), '1 time a day');
    expect(line(tester, 'Nights without stool'), '0 of 1');
    expect(line(tester, 'Steps'), '850 a day');
  });

  testWidgets('counts in the forms of each language', (tester) async {
    for (final (language, name, most, words) in [
      ('ru', 'Стул', 4, '2–4 раза в день'),
      ('ru', 'Стул', 5, '2–5 раз в день'),
      ('lt', 'Tuštinimasis', 5, '2–5 kartus per dieną'),
      ('lt', 'Tuštinimasis', 10, '2–10 kartų per dieną'),
    ]) {
      await show(
        tester,
        diaryOf(daily: [daily(2, 2, 'No'), daily(1, most, 'No')]),
        locale: Locale(language),
      );
      expect(line(tester, name), words);
    }
  });

  testWidgets('a week without answers says what will be here', (tester) async {
    const promise =
        'Fill in a questionnaire, and your answers will appear here.';
    await show(tester, diaryOf(steps: [steps(1, 5000)]));
    expect(find.text(promise), findsOneWidget);
    expect(line(tester, 'Stool'), isNull);
    expect(line(tester, 'Nights without stool'), isNull);
    expect(line(tester, 'Steps'), '5,000 a day');

    // The first questionnaire of a new patient: done as asked.
    await show(
      tester,
      diaryOf(
        eq5d5l: [
          {'date': daysAgo(0)},
        ],
      ),
    );
    expect(find.text(promise), findsNothing);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });

  testWidgets('ends with the day of answers that were saved where it is a day '
      'later', (tester) async {
    await show(tester, diaryOf(daily: [daily(-1, 6, 'No')]));
    expect(line(tester, 'Stool'), '6 times a day');
    expect(find.text('Wed'), findsOneWidget);
    expect(find.text('22'), findsOneWidget);
  });

  testWidgets('today is marked as soon as it is sent', (tester) async {
    for (final (type, mark) in [
      ('daily', find.byIcon(Icons.check_rounded)),
      ('weekly', find.text('LARS')),
      ('monthly', find.byIcon(Icons.check_rounded)),
      ('eq5d5l', find.byIcon(Icons.check_rounded)),
    ]) {
      final diary = await show(tester, diaryOf());
      expect(mark, findsNothing);
      server.answers['getDiary'] = offline();
      await server.run(() => diary.addToday(type));
      await settle(tester);
      expect(
        find.bySemanticsLabel('Tuesday, December 22, Already filled in'),
        findsOneWidget,
      );
      expect(mark, findsOneWidget);
    }
  });

  testWidgets('a week that cannot be loaded: why, and a retry', (tester) async {
    await show(tester, offline());
    expect(find.textContaining('No connection'), findsOneWidget);
    server.answers['getDiary'] = diaryOf(daily: [daily(1, 4, 'No')]);
    await server.run(() async {
      await tester.tap(find.text('Retry'));
      await settle(tester);
    });
    expect(find.textContaining('No connection'), findsNothing);
    expect(line(tester, 'Stool'), '4 times a day');

    // Not a second time where Home says it already.
    await show(tester, offline(), homeFailed: true);
    expect(find.textContaining('No connection'), findsNothing);
    expect(find.text('Retry'), findsNothing);
  });

  testWidgets('a tap on a day opens the diary there', (tester) async {
    // A small phone: the card of the day is under the chart.
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    appLanguage.value = const Locale('en');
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
    server.answers['getDiary'] = diaryOf(
      daily: [daily(4, 5, 'Yes'), daily(1, 2, 'No')],
    );
    await server.run(() async {
      await tester.pumpWidget(const MyApp());
      await settle(tester);
      await tester.tap(find.byIcon(Icons.check_rounded).first);
      await settle(tester);
      expect(find.text('December 18'), findsOneWidget);
      expect(find.text('Stool: 5'), findsOneWidget);
      expect(
        tester.getRect(find.byType(DayCard)).bottom,
        lessThan(tester.getRect(find.byIcon(Icons.event_note_rounded)).top),
      );

      // "Back" on Android leads to Home, and only from there out of the app.
      final left = <Object?>[];
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'SystemNavigator.pop') left.add(call);
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.text('My week'), findsOneWidget);
      expect(left, isEmpty);
      await tester.binding.handlePopRoute();
      expect(left, hasLength(1));

      // The link opens the diary too, on the day that was read last.
      await tester.tap(find.byIcon(Icons.chevron_right_rounded));
      await settle(tester);
      expect(find.text('December 18'), findsOneWidget);
    });
  });
}
