// The diary shows a period at a glance and one day of it in full: the last
// filled one, or the one the patient chose. It repeats what was answered, in
// the words of the questionnaires, and leaves out what was "no" or "none".

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lars_app/l10n/app_localizations.dart';
import 'package:lars_app/screens/diary/diary_screen.dart';
import 'package:lars_app/screens/diary/widgets/day_card.dart';
import 'package:lars_app/screens/diary/widgets/diary_chart_painter.dart';
import 'package:lars_app/services/diary.dart';
import 'package:lars_app/services/phone_date.dart';
import 'package:lars_app/theme/apple_style.dart';

import 'real_fonts.dart';
import 'support/fake_server.dart';

/// A daily questionnaire in which nothing was wrong, eaten or drunk.
Map<String, dynamic> quietDay(int ago) => {
  'date': daysAgo(ago),
  'bristol_scale': null,
  'stool_count': 0,
  'pads_used': 0,
  'urgency': 'No',
  'night_stools': 'No',
  'leakage': 'None',
  'incomplete_evacuation': 'No',
  'bloating': 0,
  'impact_score': 0,
  'activity_interfere': 0,
  for (final column in [...foods, ...drinks]) column: 0,
};

const foods = [
  'food_vegetables_all',
  'food_root_vegetables',
  'food_whole_grains',
  'food_whole_grain_bread',
  'food_nuts_and_seeds',
  'food_legumes',
  'food_fruits_with_skin',
  'food_berries',
  'food_soft_fruits_no_skin',
  'food_muesli_and_bran',
];
const drinks = [
  'drink_water',
  'drink_coffee',
  'drink_tea',
  'drink_alcohol',
  'drink_carbonated',
  'drink_juices',
  'drink_dairy',
  'drink_energy',
];

/// Every kind of answer on the last days of a year.
final manyAnswers = diaryOf(
  daily: [
    for (final ago in [360, 200, 20, 6, 5, 3, 1])
      {...quietDay(ago), 'stool_count': ago % 7},
  ],
  weekly: [
    for (final (ago, total) in [(300, 38), (37, 30), (9, 27), (2, 24)])
      {'date': daysAgo(ago), 'total_score': total},
  ],
  monthly: [
    {'date': daysAgo(7)},
  ],
  eq5d5l: [
    {'date': daysAgo(8)},
  ],
  steps: [
    for (var ago = 364; ago > 0; ago--)
      {'date': daysAgo(ago), 'step_count': 5000 + ago},
  ],
);

final chart = find.byWidgetPredicate(
  (widget) => widget is CustomPaint && widget.painter is DiaryChartPainter,
);

DiaryChartPainter painter(WidgetTester tester) =>
    tester.widget<CustomPaint>(chart).painter! as DiaryChartPainter;

void main() {
  setUpAll(loadRealFonts);
  setUp(() => phoneClock = () => DateTime(2026, 12, 22, 19));
  tearDown(() => phoneClock = DateTime.now);

  Future<Diary> show(
    WidgetTester tester,
    Map<String, dynamic> answer, {
    Locale locale = const Locale('en'),
    double width = 360,
  }) async {
    final server = FakeServer()..answers['getDiary'] = answer;
    final diary = Diary();
    await server.run(() async {
      await pumpHome(
        tester,
        Center(
          child: SizedBox(
            width: width,
            child: DiaryScreen(diary: diary),
          ),
        ),
        locale: locale,
      );
      unawaited(diary.refresh());
      await settle(tester);
    });
    expect(diary.data, isNotNull);
    return diary;
  }

  /// Taps the day [ago] days before today on the chart.
  Future<void> tapDay(WidgetTester tester, int ago) async {
    final x = painter(tester).xOf(DateTime.parse('${daysAgo(ago)}T00Z'));
    await tester.tapAt(tester.getTopLeft(chart) + Offset(x, 20));
    await settle(tester);
  }

  group('a day', () {
    testWidgets('with every answer, in the words of the questionnaires', (
      tester,
    ) async {
      await show(
        tester,
        diaryOf(
          daily: [
            {
              'date': daysAgo(1),
              'bristol_scale': 6,
              'stool_count': 5,
              'pads_used': 2,
              'urgency': 'Yes',
              'night_stools': 'Yes',
              'leakage': 'Liquid',
              'incomplete_evacuation': 'Yes',
              'bloating': 4,
              'impact_score': 3,
              'activity_interfere': 10,
              for (final (i, column) in foods.indexed) column: i + 1,
              for (final (i, column) in drinks.indexed) column: i + 1,
            },
          ],
          steps: [
            {'date': daysAgo(1), 'step_count': 6723},
          ],
        ),
      );
      for (final text in [
        'Stool: 5',
        'Night stools',
        'Urgent need',
        'Stool leakage: liquid',
        'Incomplete evacuation',
        'Pads used: 2',
        'Bloating: 4 of 10',
        'Impact on life: 3 of 10',
        'Activity interference: 10 of 10',
        'Stool Consistency: 6',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      for (final line in [
        'Food\nvegetables, root vegetables 2, whole grains 3, '
            'whole grain bread 4, nuts and seeds 5, legumes 6, '
            'fruits with skin 7, berries 8, soft fruits without skin 9, '
            'muesli and bran cereals 10',
        'Drinks\nwater, coffee 2, tea 3, alcohol 4, carbonated drinks 5, '
            'juices 6, dairy drinks 7, energy drinks 8',
        'Steps\n6,723',
      ]) {
        // The space before a number does not break.
        final said = line.replaceAll(RegExp(r' (?=\d)'), '\u00A0');
        expect(find.bySemanticsLabel(said), findsOneWidget, reason: line);
      }
    });

    testWidgets('without the answers that say "no", "none" or zero', (
      tester,
    ) async {
      await show(tester, diaryOf(daily: [quietDay(1)]));
      final card = find.ancestor(
        of: find.text('December 21'),
        matching: find.byType(Container),
      );
      final shown = tester
          .widgetList<Text>(
            find.descendant(of: card.last, matching: find.byType(Text)),
          )
          .map((text) => text.data)
          .toSet();
      expect(shown, {'Monday', 'December 21', 'Stool: 0'});
    });

    testWidgets('with solid leakage', (tester) async {
      await show(
        tester,
        diaryOf(
          daily: [
            {...quietDay(1), 'leakage': 'Solid'},
          ],
        ),
      );
      expect(find.text('Stool leakage: solid'), findsOneWidget);
    });

    testWidgets('with another questionnaire: the LARS total, or that it is '
        'filled in', (tester) async {
      await show(tester, manyAnswers);
      for (final (ago, text) in [
        (2, 'LARS: 24'),
        (7, 'Monthly Questionnaire'),
        (8, 'Quality of Life Questionnaire (EQ-5D-5L)'),
        (4, 'No answers on this day'),
      ]) {
        await tapDay(tester, ago);
        expect(find.text(text), findsOneWidget);
        expect(find.textContaining('Stool:'), findsNothing);
        expect(find.text('5,00$ago'), findsOneWidget); // the steps of the day
      }
    });
  });

  testWidgets('the chart draws each answer in its row and on its day', (
    tester,
  ) async {
    Map<String, dynamic> day(int ago, Map<String, dynamic> answers) => {
      ...quietDay(ago),
      'stool_count': null,
      ...answers,
    };
    await show(
      tester,
      diaryOf(
        daily: [
          day(6, {'stool_count': 4}),
          day(5, {'night_stools': 'Yes'}),
          day(4, {'urgency': 'Yes'}),
          day(3, {'leakage': 'Solid'}),
          day(0, {}),
        ],
        weekly: [
          {'date': daysAgo(5), 'total_score': 40},
          {'date': daysAgo(1), 'total_score': 10},
        ],
        steps: [
          {'date': daysAgo(2), 'step_count': 7000},
        ],
      ),
    );
    await tester.tap(find.text('Week'));
    await settle(tester);

    final canvas = TestRecordingCanvas();
    painter(tester).paint(canvas, tester.getSize(chart));
    final calls = [for (final call in canvas.invocations) call.invocation];
    List<Rect> marks(Color color) => [
      for (final call in calls)
        if (call.memberName == #drawPath)
          if (call.positionalArguments case [final Path path, final Paint paint]
              when paint.color.toARGB32() == color.toARGB32() &&
                  !path.getBounds().isEmpty)
            path.getBounds(),
    ];
    void expectDays(List<Rect> marks, List<int> ago) => expect(
      [for (final mark in marks) mark.center.dx.round()],
      [
        for (final days in ago)
          painter(tester).xOf(DateTime.utc(2026, 12, 22 - days)).round(),
      ],
    );

    final answers = marks(AppleStyle.accentSoft);
    expectDays(answers, [6, 5, 4, 3]); // stool, at night, urgent, leakage
    for (var row = 1; row < answers.length; row++) {
      expect(answers[row].top, greaterThan(answers[row - 1].bottom));
    }
    expect(painter(tester).names, (
      stool: 'Stool',
      night: 'At night',
      urgent: 'Urgent',
      leakage: 'Leakage',
      lars: 'LARS',
      steps: 'Steps',
    ));
    final steps = marks(AppleStyle.steps);
    expectDays(steps, [2]);

    final lars = [
      for (final call in calls)
        if (call.memberName == #drawCircle)
          Rect.fromCircle(
            center: call.positionalArguments[0] as Offset,
            radius: call.positionalArguments[1] as double,
          ),
    ];
    expectDays(lars, [5, 1]);
    expect(lars.first.bottom, lessThan(lars.last.top)); // 40 above 10
    expect(lars.first.top, greaterThan(answers.last.bottom));
    expect(steps.single.top, greaterThan(lars.last.bottom));

    // The band marks the day whose answers are written out below.
    final band = calls.firstWhere((call) => call.memberName == #drawRRect);
    expectDays([(band.positionalArguments.first as RRect).outerRect], [0]);
  });

  testWidgets('the new day is read out, and the whole arrow can be tapped', (
    tester,
  ) async {
    await show(tester, manyAnswers);
    final arrow = tester.getRect(find.byType(IconButton).last);
    expect(arrow.size, const Size(48, 48));
    await tester.tapAt(arrow.centerRight - const Offset(1, 0));
    await tester.pump();
    expect(
      tester.getSemantics(find.text('December 22')),
      isSemantics(
        label: 'Tuesday\nDecember 22',
        isHeader: true,
        isLiveRegion: true,
      ),
    );
  });

  testWidgets('opens on the last filled day; the arrows go day by day within '
      'the period', (tester) async {
    await show(tester, manyAnswers);
    expect(find.text('December 21'), findsOneWidget);

    IconButton arrow(IconData icon) => tester.widget(
      find.ancestor(of: find.byIcon(icon), matching: find.byType(IconButton)),
    );
    bool canGoOn() => arrow(Icons.chevron_right_rounded).onPressed != null;
    bool canGoBack() => arrow(Icons.chevron_left_rounded).onPressed != null;

    await tester.tap(find.byTooltip('Next day'));
    await tester.pump();
    expect(find.text('December 22'), findsOneWidget);
    expect(find.text('No answers on this day'), findsOneWidget);
    expect(canGoOn(), isFalse); // today

    await tester.tap(find.text('Week'));
    await settle(tester);
    for (final day in ['21', '20', '19', '18', '17', '16']) {
      expect(canGoBack(), isTrue);
      await tester.tap(find.byTooltip('Previous day'));
      await tester.pump();
      expect(find.text('December $day'), findsOneWidget);
    }
    expect(canGoBack(), isFalse); // the first of seven days
  });

  testWidgets('a chosen day stays in another period that has it', (
    tester,
  ) async {
    await show(tester, manyAnswers);
    await tapDay(tester, 9);
    expect(find.text('LARS: 27'), findsOneWidget);
    await tester.tap(find.text('3 Mo'));
    await settle(tester);
    expect(find.text('LARS: 27'), findsOneWidget);
    await tester.tap(find.text('Week')); // too short for that day
    await settle(tester);
    expect(find.text('December 21'), findsOneWidget);
    expect(painter(tester).chosenDay, DateTime.utc(2026, 12, 21));
  });

  testWidgets('a finger that slides over the chart turns the days', (
    tester,
  ) async {
    await show(tester, manyAnswers);
    final area = tester.getRect(chart);
    final finger = await tester.startGesture(area.center);
    await finger.moveBy(const Offset(-30, 0));
    await finger.moveTo(area.centerLeft);
    await tester.pump();
    expect(find.text('November 23'), findsOneWidget); // 30 days with today
    await finger.moveTo(area.centerRight + const Offset(50, 0));
    await tester.pump();
    expect(find.text('December 22'), findsOneWidget);
    await finger.up();
  });

  testWidgets('nothing moves from under the finger when a day with fewer '
      'answers comes', (tester) async {
    await show(
      tester,
      diaryOf(
        daily: [
          quietDay(2),
          {
            ...quietDay(1),
            'urgency': 'Yes',
            'night_stools': 'Yes',
            for (final column in [...foods, ...drinks]) column: 2,
          },
        ],
        weekly: [
          {'date': daysAgo(9), 'total_score': 27},
        ],
      ),
    );
    // A small phone, scrolled to the end of the page.
    tester.view.physicalSize = const Size(360, 740);
    await tester.pump();
    final unscrolled = tester.getTopLeft(chart);
    await tester.drag(find.byType(DiaryScreen), const Offset(0, -900));
    await settle(tester);
    final top = tester.getTopLeft(chart);
    expect(top.dy, lessThan(unscrolled.dy));

    await tester.tap(find.byTooltip('Previous day'));
    await settle(tester);
    expect(find.text('December 20'), findsOneWidget);
    expect(tester.getTopLeft(chart), top);

    await tester.tap(find.text('Week'));
    await settle(tester);
    expect(tester.getTopLeft(chart), top);

    // Opened from Home, the card is only as high as its answers.
    final height = tester.getSize(find.byType(DayCard)).height;
    tester
        .state<DiaryScreenState>(find.byType(DiaryScreen))
        .show(DateTime.utc(2026, 12, 20));
    await settle(tester);
    expect(tester.getSize(find.byType(DayCard)).height, lessThan(height));
  });

  testWidgets('where the days are too thin to aim at, a tap finds the closest '
      'filled one', (tester) async {
    await show(tester, manyAnswers);
    await tester.tap(find.text('Year'));
    await settle(tester);
    for (final touched in [298, 303]) {
      await tapDay(tester, touched);
      expect(find.text('LARS: 38'), findsOneWidget, reason: '$touched');
    }
    await tapDay(tester, 330); // nothing near
    expect(find.text('No answers on this day'), findsOneWidget);
  });

  testWidgets('answers that were saved where it is a day later are there too', (
    tester,
  ) async {
    await show(
      tester,
      diaryOf(
        daily: [
          {...quietDay(-1), 'stool_count': 3},
        ],
      ),
    );
    expect(find.text('December 23'), findsOneWidget);
    expect(find.text('Stool: 3'), findsOneWidget);
  });

  testWidgets('a chosen day that is not here yet, after a flight west', (
    tester,
  ) async {
    final diary = await show(tester, manyAnswers);
    diary.choose(DateTime.utc(2026, 12, 23));
    await settle(tester);
    expect(find.text('December 21'), findsOneWidget);
  });

  testWidgets('before the first answer: what will be here', (tester) async {
    await show(tester, diaryOf());
    expect(
      find.text('Fill in a questionnaire, and your answers will appear here.'),
      findsOneWidget,
    );
    expect(chart, findsNothing);
  });

  testWidgets('the chart has rows only for what there are answers to', (
    tester,
  ) async {
    Future<double> height(Map<String, dynamic> answer) async {
      await show(tester, answer);
      return tester.getSize(chart).height;
    }

    final all = await height(manyAnswers);
    final daily = await height(diaryOf(daily: [quietDay(1)]));
    final weekly = await height(
      diaryOf(
        weekly: [
          {'date': daysAgo(1), 'total_score': 24},
        ],
      ),
    );
    expect(daily, lessThan(all));
    expect(weekly, lessThan(daily));

    // Only that they are filled in is known of these: no chart at all.
    await show(
      tester,
      diaryOf(
        monthly: [
          {'date': daysAgo(1)},
        ],
      ),
    );
    expect(chart, findsNothing);
    expect(find.text('Monthly Questionnaire'), findsOneWidget);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('day names stay apart: ${locale.languageCode}', (tester) async {
      final l10n = lookupAppLocalizations(locale);
      for (final (month, day) in [
        (12, 22),
        (2, 28),
        (3, 1),
        (5, 15),
        (6, 16),
      ]) {
        phoneClock = () => DateTime(2026, month, day, 19);
        for (final width in [272.0, 332.0, 372.0, 632.0]) {
          await show(
            tester,
            diaryOf(daily: [quietDay(0)]),
            locale: locale,
            width: width,
          );
          for (final period in [
            l10n.weekly,
            l10n.monthly,
            l10n.threeMonths,
            l10n.sixMonths,
            l10n.yearly,
          ]) {
            await tester.tap(find.text(period));
            await settle(tester);
            final reason = '$period on $month-$day, $width';
            final names = painter(tester).placeTicks();
            expect(names.length, greaterThan(1), reason: reason);
            // Newest first: from the right to the left.
            var edge = tester.getSize(chart).width;
            for (final (left, name) in names) {
              expect(
                left + name.width,
                lessThanOrEqualTo(edge),
                reason: reason,
              );
              edge = left - 8;
            }
            expect(edge, greaterThanOrEqualTo(-8), reason: reason);
          }
        }
      }
    });
  }
}
