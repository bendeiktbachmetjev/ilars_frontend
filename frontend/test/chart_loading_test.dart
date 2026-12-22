// The LARS chart shows the period the patient chose last, whichever answer
// comes first, and a failed refresh does not wipe a chart that is there.

import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lars_app/widgets/lars_line_chart.dart';

import 'support/fake_server.dart';

Map<String, dynamic> score(int score) {
  final now = DateTime.now();
  final day = DateTime(now.year, now.month, now.day).toIso8601String();
  return {
    'status': 'ok',
    'data': [
      {'date': day.substring(0, 10), 'score': score},
    ],
  };
}

void main() {
  late FakeServer server;
  final chart = GlobalKey<LarsLineChartState>();
  setUp(() => server = FakeServer());

  Future<void> show(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
  }) => pumpHome(
    tester,
    Scaffold(body: LarsLineChart(key: chart)),
    locale: locale,
  );

  double shownScore(WidgetTester tester) => tester
      .widget<LineChart>(find.byType(LineChart))
      .data
      .lineBarsData
      .last
      .spots
      .last
      .y;

  testWidgets('a period chosen while another loads is the one shown', (
    tester,
  ) async {
    final answers = {
      'weekly': Completer<Object>(),
      'monthly': Completer<Object>(),
    };
    server.answers['getLarsData'] = (http.Request request) =>
        answers[request.url.queryParameters['period']]!.future as Object;
    await server.run(() async {
      await show(tester);
      await tester.tap(find.text('Monthly'));
      await settle(tester);
      expect(
        server.to('getLarsData').last.url.queryParameters['period'],
        'monthly',
      );
      answers['monthly']!.complete(score(30));
      await settle(tester);
      expect(shownScore(tester), 30);
      answers['weekly']!.complete(score(10)); // the older, slower answer
      await settle(tester);
      expect(shownScore(tester), 30);
    });
  });

  testWidgets('a failed refresh keeps the chart', (tester) async {
    server.answers['getLarsData'] = score(10);
    await server.run(() async {
      await show(tester);
      server.answers['getLarsData'] = offline();
      await chart.currentState!.refresh();
      await settle(tester);
      expect(shownScore(tester), 10);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });

  testWidgets(
    'a period that cannot be loaded: short words, not the old chart',
    (tester) async {
      server.answers['getLarsData'] = score(10);
      await server.run(() async {
        await show(tester, locale: const Locale('lt'));
        server.answers['getLarsData'] = offline();
        await tester.tap(find.text('Metai'));
        await settle(tester);
        expect(find.byType(LineChart), findsNothing);
        expect(find.textContaining('Nėra ryšio'), findsOneWidget);
        expectNoTechnicalText(tester);
        server.answers['getLarsData'] = score(20);
        await tester.tap(find.text('Metai')); // the same button again
        await settle(tester);
        expect(shownScore(tester), 20);
      });
    },
  );

  testWidgets('back to the period on screen while another one still loads', (
    tester,
  ) async {
    server.answers['getLarsData'] = score(10);
    await server.run(() async {
      await show(tester);
      server.answers['getLarsData'] = Completer<Object>().future;
      await tester.tap(find.text('Yearly'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      server.answers['getLarsData'] = offline();
      await tester.tap(find.text('Weekly'));
      await settle(tester);
      expect(shownScore(tester), 10);
      await tester.pump(const Duration(seconds: 20)); // the lost one times out
      await settle(tester);
      expect(shownScore(tester), 10);
    });
  });

  testWidgets('another patient never sees the chart of the one before', (
    tester,
  ) async {
    server.answers['getLarsData'] = score(10);
    await server.run(() async {
      await show(tester);
      SharedPreferences.setMockInitialValues({'patient_code': 'TEST-0002'});
      server.answers['getLarsData'] = offline();
      await chart.currentState!.refresh();
      await settle(tester);
      expect(find.byType(LineChart), findsNothing);
    });
  });

  testWidgets('an answer after the chart is gone does no harm', (tester) async {
    final slow = Completer<Object>();
    server.answers['getLarsData'] = slow.future;
    await server.run(() async {
      await show(tester);
      await tester.pumpWidget(const SizedBox());
      slow.complete(score(10));
      await settle(tester);
      expect(tester.takeException(), isNull);
    });
  });
}
