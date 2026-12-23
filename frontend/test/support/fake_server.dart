// A pretend iLARS server for widget tests. Nothing leaves the machine: the
// app's requests are recorded and answered by the test. Invented data only.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lars_app/l10n/app_localizations.dart';
import 'package:lars_app/services/diary.dart';

const testCode = 'TEST-0001';

/// /getNextQuestionnaire: [type] is due today.
Map<String, dynamic> due(String type) => {
  'status': 'ok',
  'questionnaire_type': type,
  'is_today_filled': false,
  'today_filled_type': null,
  'reason': 'due',
};

/// /getNextQuestionnaire: [type] was filled today.
Map<String, dynamic> filled(String type) => {
  'status': 'ok',
  'questionnaire_type': null,
  'is_today_filled': true,
  'today_filled_type': type,
  'reason': 'done',
};

/// /getDiary: rows of the server, each with its date (see [daysAgo]).
Map<String, dynamic> diaryOf({
  List<Map<String, dynamic>> daily = const [],
  List<Map<String, dynamic>> weekly = const [],
  List<Map<String, dynamic>> monthly = const [],
  List<Map<String, dynamic>> eq5d5l = const [],
  List<Map<String, dynamic>> steps = const [],
}) => {
  'status': 'ok',
  'daily': daily,
  'weekly': weekly,
  'monthly': monthly,
  'eq5d5l': eq5d5l,
  'steps': steps,
};

/// The date of the day [days] before today on the phone's clock.
String daysAgo(int days) => diaryToday()
    .subtract(Duration(days: days))
    .toIso8601String()
    .substring(0, 10);

/// What the http package throws when the phone is offline. The text names the
/// server, which the patient must never see.
http.ClientException offline() => http.ClientException(
  'SocketException: Failed host lookup',
  Uri.parse('https://server.test/x'),
);

class FakeServer {
  /// Path without "/" -> a JSON map, an http.Response, an exception to throw,
  /// a Future of one of these (to answer later), or a function of the request.
  final Map<String, Object> answers = {
    'getNextQuestionnaire': due('daily'),
    'getDiary': diaryOf(),
    'getPatientProfile': {
      'status': 'ok',
      'email': null,
      'agreed_to_terms': true,
      'agreed_to_promos': false,
    },
    'validatePatientCode': {'status': 'ok', 'valid': true},
  };

  final List<http.Request> requests = [];

  List<http.Request> to(String path) => [
    for (final r in requests)
      if (r.url.path == '/$path') r,
  ];

  Map<String, dynamic> lastBody(String path) =>
      jsonDecode(to(path).last.body) as Map<String, dynamic>;

  Future<http.Response> _handle(http.Request request) async {
    requests.add(request);
    final rule = answers[request.url.path.substring(1)];
    final answer = await Future<Object?>.value(
      rule is Object Function(http.Request) ? rule(request) : rule,
    );
    if (answer is http.Response) return answer;
    if (answer is Map) {
      return http.Response(
        jsonEncode(answer),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }
    if (answer != null) throw answer;
    return http.Response('{"detail": "no such route in the test"}', 404);
  }

  Future<T> run<T>(Future<T> Function() body) =>
      http.runWithClient(body, () => MockClient(_handle));
}

/// Shows [home] the way the app does, on a window tall enough to tap
/// everything without scrolling, for a logged-in patient unless [code] is null.
Future<void> pumpHome(
  WidgetTester tester,
  Widget home, {
  String? code = testCode,
  Locale locale = const Locale('en'),
}) async {
  tester.view.physicalSize = const Size(800, 6000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({
    if (code != null) 'patient_code': code,
  });
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    ),
  );
  await settle(tester);
}

/// Lets pending answers arrive and be drawn. Not pumpAndSettle: a loading
/// indicator never settles.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// No text on screen may show an exception or the server's address.
void expectNoTechnicalText(WidgetTester tester) {
  final shown = tester
      .widgetList<Text>(find.byType(Text))
      .map((t) => t.data ?? '');
  for (final text in shown) {
    expect(
      text,
      isNot(matches(RegExp('Exception|https?:|server\\.test|Instance of'))),
    );
  }
}
