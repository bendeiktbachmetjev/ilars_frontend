// The steps of each day go to the server under that day's date, also around
// the days when the clocks change. That part means something only in a zone
// that has such days:
//
//   TZ=Europe/Vilnius flutter test test/step_sync_test.dart
//   TZ=America/Chicago flutter test test/step_sync_test.dart

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lars_app/main.dart';
import 'package:lars_app/services/step_tracking_service.dart';

import 'support/fake_phone.dart';

String date(DateTime day) => day.toString().substring(0, 10);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakePhone phone;
  late StepTrackingService service;
  Future<void> sync() => phone.serve(service.syncSteps);

  setUp(() {
    SharedPreferences.setMockInitialValues({'patient_code': 'TEST01'});
    phone = FakePhone();
    service = StepTrackingService();
  });

  /// 1000, 1001, … steps on every day from [first] to yesterday.
  Map<String, int> walk({required DateTime first}) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expected = <String, int>{};
    for (var i = 0; ; i++) {
      final day = DateTime(first.year, first.month, first.day + i);
      if (!day.isBefore(today)) return expected;
      expected[date(day)] = phone.steps[day] = 1000 + i;
    }
  }

  test('every day is read from midnight to midnight, under its own date', () {
    // From March: over both clock changes of 2026.
    final expected = walk(first: DateTime(2026, 3, 1));
    phone.stepsFrom = '2026-03-01';
    return sync().then((_) {
      expect(phone.sentSteps, expected);
      for (final (from, to) in phone.readIntervals) {
        expect(from, DateTime(from.year, from.month, from.day));
        expect(
          to.add(const Duration(milliseconds: 1)),
          DateTime(from.year, from.month, from.day + 1),
        );
      }
    });
  });

  test('yesterday is included also right after a clock change', () {
    for (final (now, yesterday) in [
      // Lithuania: 29 March and 25 October 2026.
      (DateTime(2026, 3, 30, 8), DateTime(2026, 3, 29)),
      (DateTime(2026, 10, 26, 8), DateTime(2026, 10, 25)),
      // US: 8 March and 1 November 2026.
      (DateTime(2026, 3, 9, 8), DateTime(2026, 3, 8)),
      (DateTime(2026, 11, 2, 8), DateTime(2026, 11, 1)),
    ]) {
      final start = DateTime(now.year, now.month, now.day - 5);
      expect(stepDaysToSync(start, now), [
        for (var i = 0; i < 5; i++)
          DateTime(start.year, start.month, start.day + i),
      ]);
      expect(stepDaysToSync(start, now).last, yesterday);
    }
  });

  test('nothing to read when the server has yesterday already', () {
    final now = DateTime.now();
    expect(
      stepDaysToSync(DateTime(now.year, now.month, now.day), now),
      isEmpty,
    );
  });

  test('several calls at once: one sync at a time, the days sent once', () {
    final now = DateTime.now();
    final expected = walk(first: DateTime(now.year, now.month, now.day - 3));
    phone.stepsFrom = expected.keys.first;
    phone.beforeAnswer = (_) =>
        Future.delayed(const Duration(milliseconds: 10));
    return phone.serve(() async {
      service.syncSteps();
      service.syncSteps();
      await service.syncSteps();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(phone.mostAtOnce, 1);
      expect(phone.sentSteps, expected);
      expect(phone.readIntervals, hasLength(3));
      expect(phone.requests.where((r) => r == '/sendSteps'), hasLength(1));
    });
  });

  test('a code changed during a sync gets its own sync', () {
    final slow = Completer<void>();
    phone.beforeAnswer = (_) => slow.future;
    return phone.serve(() async {
      service.syncSteps();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(phone.lastCode, 'TEST01');
      SharedPreferences.setMockInitialValues({'patient_code': 'TEST02'});
      service.syncSteps();
      slow.complete();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(phone.lastCode, 'TEST02');
      expect(phone.mostAtOnce, 1);
    });
  });

  testWidgets('a server that never answers does not block the next sync', (
    tester,
  ) async {
    phone.beforeAnswer = (_) => Completer<void>().future;
    await phone.serve(() async {
      service.syncSteps();
      await tester.pump(const Duration(seconds: 10));
      phone.beforeAnswer = null;
      service.syncSteps();
      await tester.pump(const Duration(seconds: 9));
      expect(phone.requests, hasLength(1));
      await tester.pump(const Duration(seconds: 1)); // 20 s: the call gives up
      await tester.pump();
      expect(phone.requests, hasLength(2));
    });
  });

  group('the question about the steps', () {
    int asked() => phone.count('requestAuthorization');
    int synced() =>
        phone.requests.where((r) => r == '/getStepsSyncInfo').length;

    test('refused: not repeated until the next start of the app', () async {
      phone.mayReadSteps = false;
      phone.onAskForSteps = () async => false;
      // Closing the question brings the app to the front, which syncs again.
      for (var i = 0; i < 3; i++) {
        await sync();
      }
      expect((asked(), synced()), (1, 0));

      // Allowed later, in the phone's settings.
      phone.mayReadSteps = true;
      await sync();
      expect((asked(), synced()), (1, 1));
    });

    test('allowed before: no question', () async {
      await sync();
      expect((asked(), synced()), (0, 1));
    });

    test('an iPhone does not tell what was answered: asked once', () async {
      phone.mayReadSteps = null;
      await sync();
      await sync();
      expect((asked(), synced()), (1, 2));
    });

    test('no patient code: no question', () async {
      SharedPreferences.setMockInitialValues({});
      phone.mayReadSteps = false;
      await sync();
      expect((asked(), synced()), (0, 0));
    });
  });

  testWidgets('steps that were just sent get into the diary', (tester) async {
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    phone.steps[yesterday] = 4321;
    phone.stepsFrom = date(yesterday);
    SharedPreferences.setMockInitialValues({
      'patient_code': 'TEST01',
      'has_seen_health_disclosure': true,
    });
    await phone.serve(() async {
      await tester.pumpWidget(const MyApp());
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(phone.sentSteps, {date(yesterday): 4321});
      expect(
        phone.requests.lastIndexOf('/getDiary'),
        greaterThan(phone.requests.indexOf('/sendSteps')),
      );
      await tester.pumpWidget(const SizedBox());
    });
  });
}
