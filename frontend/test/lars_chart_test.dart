// The chart names the day and the value it shows: the latest ones, or those
// of the day the patient touches. The names of the days under it stay apart
// at every width, period and language.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lars_app/l10n/app_localizations.dart';
import 'package:lars_app/widgets/lars_chart_painter.dart';
import 'package:lars_app/widgets/lars_line_chart.dart';

import 'real_fonts.dart';

DateTime day(int daysAgo) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day - daysAgo);
}

/// LARS once a week, the last one 2 days ago; steps every day until yesterday.
Future<http.Response> server(http.Request request) async {
  final format = DateFormat('yyyy-MM-dd');
  return http.Response(
    jsonEncode({
      'status': 'ok',
      'data': switch (request.url.path) {
        '/getLarsData' => [
          for (final (ago, score) in [(16, 33), (9, 28), (2, 24)])
            {'date': format.format(day(ago)), 'score': score},
        ],
        _ => [
          for (var ago = 30; ago > 0; ago--)
            {'date': format.format(day(ago)), 'steps': 5000 + ago},
        ],
      },
    }),
    200,
  );
}

Future<void> pumpChart(
  WidgetTester tester, {
  Locale locale = const Locale('en'),
  double width = 340,
}) async {
  SharedPreferences.setMockInitialValues({'patient_code': 'DEMO-0001'});
  await tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Center(
          child: SizedBox(width: width, child: const LarsLineChart()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

final chart = find.byWidgetPredicate(
  (widget) => widget is CustomPaint && widget.painter is LarsChartPainter,
);

LarsChartPainter painter(WidgetTester tester) =>
    tester.widget<CustomPaint>(chart).painter! as LarsChartPainter;

void main() {
  setUpAll(loadRealFonts);

  Future<void> withServer(Future<void> Function() body) =>
      http.runWithClient(body, () => MockClient(server));

  testWidgets('shows the latest values, or those of the touched day', (
    tester,
  ) async {
    await withServer(() async {
      await pumpChart(tester);
      String date(int daysAgo) => DateFormat.MMMd('en').format(day(daysAgo));
      expect(find.text('LARS · ${date(2)}'), findsOneWidget);
      expect(find.text('24'), findsOneWidget);
      expect(find.text('Steps · ${date(1)}'), findsOneWidget);
      expect(find.text('5,001'), findsOneWidget);

      final area = tester.getRect(chart);
      double x = area.width;
      while (painter(tester).dayAt(x, area.width) != day(10)) {
        x--;
      }
      await tester.tapAt(area.centerLeft + Offset(x, 0));
      await tester.pump();
      expect(find.text('LARS · ${date(9)}'), findsOneWidget); // the closest
      expect(find.text('28'), findsOneWidget);
      expect(find.text('Steps · ${date(10)}'), findsOneWidget);
      expect(find.text('5,010'), findsOneWidget);
    });
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('day names stay apart: ${locale.languageCode}', (tester) async {
      final l10n = lookupAppLocalizations(locale);
      await withServer(() async {
        await pumpChart(tester, locale: locale);
        for (final period in [
          l10n.weekly,
          l10n.monthly,
          l10n.threeMonths,
          l10n.sixMonths,
          l10n.yearly,
        ]) {
          await tester.tap(find.text(period));
          await tester.pumpAndSettle();
          for (final width in [240.0, 300.0, 340.0, 600.0]) {
            final names = painter(tester).placeTicks(width);
            expect(names.length, greaterThan(1), reason: '$period, $width');
            double edge = width; // newest first: from the right to the left
            for (final (left, name) in names) {
              expect(
                left + name.width,
                lessThanOrEqualTo(edge),
                reason: '$period, $width',
              );
              edge = left - 8;
            }
            expect(edge, greaterThanOrEqualTo(-8));
          }
        }
      });
    });
  }
}
