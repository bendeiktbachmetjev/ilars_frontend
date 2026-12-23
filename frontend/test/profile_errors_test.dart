// The profile: every failure is said in the patient's language, the screen is
// never stuck on its spinner, and one patient never sees another one's e-mail.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lars_app/screens/profile/profile_screen.dart';

import 'support/fake_server.dart';

Map<String, dynamic> profile({String? email, bool promos = false}) => {
  'status': 'ok',
  'email': email,
  'agreed_to_terms': true,
  'agreed_to_promos': promos,
};

void main() {
  late FakeServer server;
  final screen = GlobalKey<ProfileScreenState>();
  setUp(() => server = FakeServer());

  Future<void> show(WidgetTester tester) => pumpHome(
    tester,
    Scaffold(body: ProfileScreen(key: screen)),
    locale: const Locale('ru'),
  );

  Future<void> tap(WidgetTester tester, String button) async {
    await tester.tap(find.text(button).last);
    await settle(tester);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expectNoTechnicalText(tester);
  }

  Future<String?> savedCode() async =>
      (await SharedPreferences.getInstance()).getString('patient_code');

  group('changing the code', () {
    for (final (why, answer, words) in [
      ('no connection', offline() as Object, 'Нет связи'),
      (
        'unknown code',
        {'status': 'error', 'detail': 'Invalid patient code'},
        'код пациента не найден',
      ),
    ]) {
      testWidgets('$why: said so, the old code stays', (tester) async {
        server.answers['validatePatientCode'] = answer;
        await server.run(() async {
          await show(tester);
          await tester.enterText(find.byType(TextField).first, 'TEST-0002');
          await tap(tester, 'Сохранить');
          expect(find.textContaining(words), findsOneWidget);
          expect(find.textContaining('Invalid'), findsNothing);
          expect(find.text('TEST-0002'), findsOneWidget);
          expect(await savedCode(), testCode);
        });
      });
    }

    testWidgets('an empty field is said so', (tester) async {
      await server.run(() async {
        await show(tester);
        await tester.enterText(find.byType(TextField).first, '');
        await tap(tester, 'Сохранить');
        expect(find.text('Введите код пациента'), findsOneWidget);
      });
    });
  });

  for (final (why, answer, words) in [
    ('no connection', offline() as Object, 'Нет связи'),
    ('a refusal', {'status': 'error'}, 'Сервер сейчас не отвечает'),
  ]) {
    testWidgets('unsubscribing, $why: said so, still subscribed', (
      tester,
    ) async {
      server.answers['getPatientProfile'] = profile(
        email: 'test@example.com',
        promos: true,
      );
      server.answers['unsubscribePatient'] = answer;
      await server.run(() async {
        await show(tester);
        await tap(tester, 'Отписаться от рекламных писем');
        expect(find.textContaining(words), findsOneWidget);
        expect(find.text('Отписаться от рекламных писем'), findsOneWidget);
      });
    });

    testWidgets('subscribing, $why: said so, the typed e-mail stays', (
      tester,
    ) async {
      server.answers['subscribePatient'] = answer;
      await server.run(() async {
        await show(tester);
        await tester.enterText(find.byType(TextField).last, 'new@example.com');
        await tap(tester, 'Подписаться на рекламные письма');
        expect(find.textContaining(words), findsOneWidget);
        expect(find.text('new@example.com'), findsOneWidget);
      });
    });
  }

  testWidgets('subscribing without an e-mail is said so', (tester) async {
    await server.run(() async {
      await show(tester);
      await tap(tester, 'Подписаться на рекламные письма');
      expect(find.text('Введите адрес электронной почты'), findsOneWidget);
      expect(server.to('subscribePatient'), isEmpty);
    });
  });

  testWidgets('unsubscribed, but the reload fails: shown as unsubscribed', (
    tester,
  ) async {
    server.answers['getPatientProfile'] = profile(
      email: 'test@example.com',
      promos: true,
    );
    server.answers['unsubscribePatient'] = {'status': 'ok'};
    await server.run(() async {
      await show(tester);
      server.answers['getPatientProfile'] = offline();
      await tap(tester, 'Отписаться от рекламных писем');
      expect(find.text('test@example.com'), findsNothing);
      expect(find.text('Подписаться на рекламные письма'), findsWidgets);
    });
  });

  testWidgets('subscribed, but the reload fails: shown as subscribed', (
    tester,
  ) async {
    server.answers['subscribePatient'] = {'status': 'ok'};
    await server.run(() async {
      await show(tester);
      await tester.enterText(find.byType(TextField).last, 'new@example.com');
      server.answers['getPatientProfile'] = offline();
      await tap(tester, 'Подписаться на рекламные письма');
      expect(find.text('new@example.com'), findsOneWidget);
      expect(find.text('Отписаться от рекламных писем'), findsOneWidget);
    });
  });

  testWidgets(
    'a new code reaches the dashboard without waiting for the profile',
    (tester) async {
      var told = 0;
      await server.run(() async {
        await pumpHome(
          tester,
          Scaffold(body: ProfileScreen(onPatientCodeChanged: () => told++)),
        );
        server.answers['getPatientProfile'] = Completer<Object>().future;
        await tester.enterText(find.byType(TextField).first, 'test-0002');
        await tester.tap(find.text('Save'));
        await settle(tester);
        expect(await savedCode(), 'TEST-0002');
        expect(told, 1);
        await tester.pump(
          const Duration(seconds: 20),
        ); // gives up on the profile
        await settle(tester);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(told, 1);
      });
    },
  );

  testWidgets('a failed reload keeps what is known', (tester) async {
    server.answers['getPatientProfile'] = profile(
      email: 'test@example.com',
      promos: true,
    );
    await server.run(() async {
      await show(tester);
      server.answers['getPatientProfile'] = offline();
      await screen.currentState!.loadProfile();
      await settle(tester);
      expect(find.text('test@example.com'), findsOneWidget);
      expect(find.text('Отписаться от рекламных писем'), findsOneWidget);
    });
  });

  testWidgets('an e-mail that arrives after logging out is not shown', (
    tester,
  ) async {
    await server.run(() async {
      await show(tester);
      final slow = Completer<Object>();
      server.answers['getPatientProfile'] = slow.future;
      unawaited(screen.currentState!.loadProfile());
      await settle(tester);
      await tap(tester, 'Выйти');
      slow.complete(profile(email: 'test@example.com'));
      await settle(tester);
      expect(find.text('test@example.com'), findsNothing);
      expect(find.text(testCode), findsNothing);
    });
  });
}
