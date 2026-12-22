// What the patient taps is what the server gets: every answer of the four
// questionnaires, under the server's own names and values.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lars_app/l10n/app_localizations.dart';
import 'package:lars_app/screens/questionnaires/daily_questionnaire_screen.dart';
import 'package:lars_app/screens/questionnaires/eq5d5l_questionnaire_screen.dart';
import 'package:lars_app/screens/questionnaires/monthly_questionnaire_screen.dart';
import 'package:lars_app/screens/questionnaires/weekly_questionnaire_screen.dart';

/// Opens [screen], lets [answer] fill it in, submits it and returns what was
/// sent. The screen must close with `true`, which refreshes the dashboard.
Future<Map<String, dynamic>> submitted(
  WidgetTester tester,
  Widget screen,
  Future<void> Function() answer,
) async {
  // Tall enough to reach every question without scrolling.
  tester.view.physicalSize = const Size(800, 6000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'patient_code': 'DEMO-0001'});
  final requests = <http.Request>[];
  bool? result;
  await http.runWithClient(
    () async {
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(),
        ),
      );
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push(MaterialPageRoute<bool>(builder: (_) => screen))
          .then((value) => result = value);
      await tester.pumpAndSettle();
      await answer();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();
    },
    () => MockClient((request) async {
      requests.add(request);
      return http.Response('{"status":"ok"}', 200);
    }),
  );
  expect(result, isTrue);
  return jsonDecode(requests.single.body) as Map<String, dynamic>;
}

/// Taps the slider of the question [label] at [value] out of 10.
Future<void> slide(WidgetTester tester, String label, int value) async {
  final track = tester.getRect(beside<Slider>(label)).deflate(13);
  await tester.tapAt(track.centerLeft + Offset(track.width * value / 10, 0));
  await tester.pump();
}

/// The smallest part of the page that holds both [label] and a [T].
Finder beside<T extends Widget>(String label) => find.descendant(
  of: find
      .ancestor(
        of: find.text(label),
        matching: find.byWidgetPredicate(
          (widget) => widget is Row || widget is Column,
        ),
      )
      .evaluate()
      .map((element) => find.byElementPredicate((e) => e == element))
      .firstWhere(
        (part) => find
            .descendant(of: part, matching: find.byType(T))
            .evaluate()
            .isNotEmpty,
      ),
  matching: find.byType(T),
);

void main() {
  testWidgets('daily', (tester) async {
    Future<void> count(String label, {int more = 0, int less = 0}) async {
      for (var i = 0; i < more; i++) {
        await tester.tap(beside<IconButton>(label).last);
        await tester.pump();
      }
      for (var i = 0; i < less; i++) {
        await tester.tap(beside<IconButton>(label).first);
        await tester.pump();
      }
    }

    final body = await submitted(
      tester,
      const DailyQuestionnaireScreen(),
      () async {
        await count('Stool/day', more: 4, less: 1);
        await count('Pads used', more: 1);
        await tester.tap(find.text('Yes').at(0)); // urgency
        await tester.tap(find.text('No').at(1)); // at night
        await tester.tap(find.text('Liquid'));
        await tester.tap(find.text('Yes').at(2)); // incomplete evacuation
        await slide(tester, 'Bloating', 7);
        await slide(tester, 'Impact on life', 0);
        await slide(tester, 'Activity interference', 10);
        await count('Water', more: 3);
        await count('Coffee', more: 2, less: 2); // changed their mind
        await count('Energy drinks', more: 1);
        await count('Root vegetables', more: 2);
        await count('Muesli and bran cereals', more: 1);
        await tester.tap(find.text('4')); // the stool picture
      },
    );
    expect(body['raw_data'], {
      'stool_count': 3,
      'pads_used': 1,
      'urgency': 'Yes',
      'night_stools': 'No',
      'leakage': 'Liquid',
      'incomplete_evacuation': 'Yes',
      'bloating': 7,
      'impact_score': 0,
      'activity_interfere': 10,
    });
    expect(body['drink_consumption'], {'water': 3, 'energy_drinks': 1});
    expect(body['food_consumption'], {
      'root_vegetables': 2,
      'muesli_and_bran_cereals': 1,
    });
    expect(body['bristol_scale'], 4);
  });

  testWidgets('weekly', (tester) async {
    final body = await submitted(
      tester,
      const WeeklyQuestionnaireScreen(),
      () async {
        await tester.tap(find.text('Yes, at least once per week').at(0));
        await tester.tap(find.text('No, never').at(1));
        await tester.tap(find.text('1-3 times per day (24 hours)'));
        await tester.tap(find.text('Yes, less than once per week').at(2));
        await tester.tap(find.text('Yes, at least once per week').at(3));
      },
    );
    expect(body, containsPair('flatus_control', 2));
    expect(body, containsPair('liquid_stool_leakage', 0));
    expect(body, containsPair('bowel_frequency', 2));
    expect(body, containsPair('repeat_bowel_opening', 1));
    expect(body, containsPair('urgency_to_toilet', 2));
    expect(body['raw_data'], {'total_score': 7 + 0 + 0 + 9 + 16});
  });

  testWidgets('monthly', (tester) async {
    final body = await submitted(
      tester,
      const MonthlyQuestionnaireScreen(),
      () async {
        for (final (question, answer) in [4, 1, 3, 2, 1].indexed) {
          await tester.tap(find.text('$answer').at(question));
        }
        await slide(tester, 'I feel in control of my bowel symptoms', 9);
        await slide(tester, 'Overall satisfaction with bowel function', 4);
      },
    );
    expect(body['raw_data'], {
      'avoid_travel': 4,
      'avoid_social': 1,
      'embarrassed': 3,
      'worry_notice': 2,
      'depressed': 1,
      'control': 9,
      'satisfaction': 4,
    });
    expect(body['qol_score'], 7); // the mean of the last two, rounded
  });

  testWidgets('scrolling with a finger on a slider answers nothing', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MonthlyQuestionnaireScreen(),
      ),
    );
    final slider = find.byType(Slider).first;
    await tester.ensureVisible(slider);
    await tester.pumpAndSettle();
    final Offset before = tester.getCenter(slider);
    final finger = await tester.startGesture(before);
    await tester.pump(const Duration(milliseconds: 400));
    for (var i = 0; i < 10; i++) {
      await finger.moveBy(const Offset(2, 15));
      await tester.pump();
    }
    await finger.up();
    await tester.pumpAndSettle();
    expect(tester.getCenter(slider).dy, greaterThan(before.dy + 50));
    expect(find.text('—'), findsNWidgets(2)); // neither slider has a value
  });

  testWidgets('EQ-5D-5L', (tester) async {
    final body = await submitted(
      tester,
      const Eq5d5lQuestionnaireScreen(),
      () async {
        await tester.tap(find.text('I am unable to walk about'));
        await tester.tap(
          find.text('I have no problems washing or dressing myself'),
        );
        await tester.tap(
          find.text('I have slight problems doing my usual activities'),
        );
        await tester.tap(find.text('I have severe pain or discomfort'));
        await tester.tap(find.text('I am moderately anxious or depressed'));
        // The scale stands upright: 100 is on top.
        final scale = tester.getRect(find.byType(Slider)).deflate(13);
        await tester.tapAt(scale.topCenter + Offset(0, scale.height * 0.3));
      },
    );
    const answers = {
      'mobility': 4,
      'self_care': 0,
      'usual_activities': 1,
      'pain_discomfort': 3,
      'anxiety_depression': 2,
      'health_vas': 70,
    };
    expect(body['raw_data'], answers);
    for (final MapEntry(:key, :value) in answers.entries) {
      expect(body, containsPair(key, value));
    }
  });
}
