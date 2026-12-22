// Every call to the server: it tells the phone's own date, it ends after a
// while even if the server never answers, and a failure says what went wrong
// in words the patient can read. Invented data only.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:lars_app/l10n/app_localizations.dart';
import 'package:lars_app/services/api_error.dart';
import 'package:lars_app/services/api_service.dart';
import 'package:lars_app/services/phone_date.dart';

import 'support/fake_server.dart';

final api = ApiService();

final calls = <String, Future<Object?> Function()>{
  'sendWeekly': () => api.sendWeekly(
    patientCode: testCode,
    flatusControl: 0,
    liquidStoolLeakage: 0,
    bowelFrequency: 0,
    repeatBowelOpening: 0,
    urgencyToToilet: 0,
  ),
  'sendDaily': () => api.sendDaily(patientCode: testCode),
  'sendMonthly': () => api.sendMonthly(patientCode: testCode),
  'sendEq5d5l': () => api.sendEq5d5l(
    patientCode: testCode,
    mobility: 0,
    selfCare: 0,
    usualActivities: 0,
    painDiscomfort: 0,
    anxietyDepression: 0,
  ),
  'getLarsData': () => api.getLarsData(patientCode: testCode, period: 'weekly'),
  'validatePatientCode': () => api.validatePatientCode(patientCode: testCode),
  'updatePatientProfile': () => api.updatePatientProfile(
    patientCode: testCode,
    agreedToTerms: true,
    agreedToPromos: false,
  ),
  'getPatientProfile': () => api.getPatientProfile(patientCode: testCode),
  'unsubscribePatient': () => api.unsubscribePatient(patientCode: testCode),
  'subscribePatient': () =>
      api.subscribePatient(patientCode: testCode, email: 'test@example.com'),
  'sendSteps': () => api.sendSteps(patientCode: testCode, steps: []),
  'getStepsSyncInfo': () => api.getStepsSyncInfo(patientCode: testCode),
  'getStepsChartData': () =>
      api.getStepsChartData(patientCode: testCode, period: 'weekly'),
  'getNextQuestionnaire': () => api.getNextQuestionnaire(patientCode: testCode),
  'getTodayEntry': () =>
      api.getTodayEntry(patientCode: testCode, type: 'daily'),
};

Matcher failsAs(ApiErrorKind kind) =>
    throwsA(isA<ApiException>().having((e) => e.kind, 'kind', kind));

void main() {
  late FakeServer server;
  setUp(() => server = FakeServer());
  tearDown(() => phoneClock = DateTime.now);

  for (final MapEntry(key: path, value: call) in calls.entries) {
    group(path, () {
      test('sends the phone\'s date and the patient code', () async {
        phoneClock = () => DateTime(2026, 3, 8, 23, 59);
        server.answers[path] = {'status': 'ok'};
        await server.run(call);
        final headers = server.to(path).single.headers;
        expect(headers['X-Local-Date'], '2026-03-08');
        expect(headers['X-Patient-Code'], testCode);
      });

      testWidgets('stops waiting after 20 seconds', (tester) async {
        server.answers[path] = Completer<Object>().future; // never answers
        Object? error;
        unawaited(
          server.run(() async {
            try {
              await call();
            } catch (e) {
              error = e;
            }
          }),
        );
        await tester.pump(const Duration(seconds: 19));
        expect(error, isNull);
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        expect(
          error,
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noConnection,
          ),
        );
      });

      test('tells no connection from a server problem', () async {
        await server.run(() async {
          server.answers[path] = offline();
          await expectLater(call(), failsAs(ApiErrorKind.noConnection));
          // The step sync reads the status itself.
          if (path == 'sendSteps') return;
          server.answers[path] = http.Response('{"detail": "no"}', 404);
          await expectLater(call(), failsAs(ApiErrorKind.notFound));
          server.answers[path] = http.Response('{"detail": "no"}', 429);
          await expectLater(call(), failsAs(ApiErrorKind.tooManyRequests));
          server.answers[path] = http.Response('oops', 500);
          await expectLater(call(), failsAs(ApiErrorKind.server));
          // A proxy's web page instead of an answer.
          if (path.startsWith('send')) return;
          server.answers[path] = http.Response('<html></html>', 200);
          await expectLater(call(), failsAs(ApiErrorKind.server));
        });
      });
    });
  }

  test('a code the phone cannot send is an unknown code', () async {
    // What dart:io throws for a header with Cyrillic letters.
    server.answers['validatePatientCode'] = const FormatException(
      'Invalid HTTP header field value',
    );
    await server.run(
      () => expectLater(
        api.validatePatientCode(patientCode: 'ТЕСТ-0001'),
        failsAs(ApiErrorKind.notFound),
      ),
    );
  });

  for (final locale in AppLocalizations.supportedLocales) {
    test('error texts for the patient: $locale', () async {
      final l10n = await AppLocalizations.delegate.load(locale);
      final texts = {
        for (final kind in ApiErrorKind.values)
          apiErrorText(l10n, ApiException(kind, statusCode: 500)),
      };
      expect(texts, hasLength(ApiErrorKind.values.length));
      // Anything unexpected reads as a server problem, never as code.
      texts.add(apiErrorText(l10n, StateError('at https://server.test')));
      expect(texts, hasLength(ApiErrorKind.values.length));
      for (final text in texts) {
        expect(text, isNot(matches(RegExp(r'Exception|https?:|\d{3}'))));
      }
    });
  }

  test('Russian: 1-3 раза, 4-7 раз', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('ru'));
    expect(l10n.timesPerDay('1', '3'), startsWith('1-3 раза в день'));
    expect(l10n.timesPerDay('4', '7'), startsWith('4-7 раз в день'));
  });

  test('the date has two digits for month and day', () {
    phoneClock = () => DateTime(2027, 1, 2);
    expect(phoneDate(), '2027-01-02');
  });
}
