// Logging in: what goes wrong is said in the patient's language, and logging
// in again on a new phone does not wipe what the server already has.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lars_app/screens/dashboard/widgets/inline_login_form.dart';

import 'support/fake_server.dart';

void main() {
  late FakeServer server;
  late int loggedIn;
  setUp(() {
    server = FakeServer();
    server.answers['updatePatientProfile'] = {'status': 'ok'};
    loggedIn = 0;
  });

  Future<void> show(WidgetTester tester) => pumpHome(
    tester,
    Scaffold(body: InlineLoginForm(onLoginSuccess: () => loggedIn++)),
    code: null,
    locale: const Locale('ru'),
  );

  Future<void> fillAndLogIn(
    WidgetTester tester, {
    String code = testCode,
    String email = '',
    bool terms = true,
    bool promos = false,
  }) async {
    await tester.enterText(find.byType(TextField).first, code);
    await tester.enterText(find.byType(TextField).last, email);
    if (terms) await tester.tap(find.byType(CheckboxListTile).first);
    if (promos) await tester.tap(find.byType(CheckboxListTile).last);
    await tester.tap(find.text('Войти'));
    await settle(tester);
    expectNoTechnicalText(tester);
  }

  Future<String?> savedCode() async =>
      (await SharedPreferences.getInstance()).getString('patient_code');

  testWidgets('an empty code', (tester) async {
    await server.run(() async {
      await show(tester);
      await fillAndLogIn(tester, code: '  ');
      expect(find.text('Введите код пациента'), findsOneWidget);
      expect(server.requests, isEmpty);
    });
  });

  testWidgets('the terms not accepted', (tester) async {
    await server.run(() async {
      await show(tester);
      await fillAndLogIn(tester, terms: false);
      expect(find.textContaining('Чтобы войти, примите'), findsOneWidget);
      expect(server.requests, isEmpty);
    });
  });

  testWidgets('a wrong code: clear words, nothing saved, one can try again', (
    tester,
  ) async {
    server.answers['validatePatientCode'] = {
      'status': 'error',
      'detail': 'Invalid patient code',
    };
    await server.run(() async {
      await show(tester);
      await fillAndLogIn(tester);
      expect(find.textContaining('код пациента не найден'), findsOneWidget);
      expect(find.textContaining('Invalid'), findsNothing);
      expect(server.to('updatePatientProfile'), isEmpty);
      expect(await savedCode(), isNull);
      expect(loggedIn, 0);

      server.answers['validatePatientCode'] = {'status': 'ok', 'valid': true};
      await tester.tap(find.text('Войти'));
      await settle(tester);
      expect(await savedCode(), testCode);
      expect(loggedIn, 1);
    });
  });

  testWidgets('no connection, then a second try', (tester) async {
    server.answers['validatePatientCode'] = offline();
    await server.run(() async {
      await show(tester);
      await fillAndLogIn(tester);
      expect(find.textContaining('Нет связи'), findsOneWidget);
      server.answers['validatePatientCode'] = {'status': 'ok', 'valid': true};
      await tester.tap(find.text('Войти'));
      await settle(tester);
      expect(loggedIn, 1);
    });
  });

  testWidgets('too many tries', (tester) async {
    server.answers['validatePatientCode'] = http.Response('{}', 429);
    await server.run(() async {
      await show(tester);
      await fillAndLogIn(tester);
      expect(find.textContaining('Подождите минуту'), findsOneWidget);
    });
  });

  testWidgets('a first login records the consent', (tester) async {
    await server.run(() async {
      await show(tester);
      await fillAndLogIn(tester);
      expect(server.lastBody('updatePatientProfile'), {
        'email': null,
        'agreed_to_terms': true,
        'agreed_to_promos': false,
      });
    });
  });

  testWidgets('no e-mail typed: the stored one and its consent stay', (
    tester,
  ) async {
    server.answers['getPatientProfile'] = {
      'status': 'ok',
      'email': 'test@example.com',
      'agreed_to_terms': true,
      'agreed_to_promos': true,
    };
    await server.run(() async {
      await show(tester);
      await fillAndLogIn(tester);
      expect(server.lastBody('updatePatientProfile'), {
        'email': 'test@example.com',
        'agreed_to_terms': true,
        'agreed_to_promos': true,
      });
      expect(loggedIn, 1);
    });
  });

  testWidgets('a typed e-mail goes out as the form says', (tester) async {
    server.answers['getPatientProfile'] = {
      'status': 'ok',
      'email': 'test@example.com',
      'agreed_to_terms': true,
      'agreed_to_promos': false,
    };
    await server.run(() async {
      await show(tester);
      await fillAndLogIn(tester, email: 'new@example.com', promos: true);
      expect(server.lastBody('updatePatientProfile'), {
        'email': 'new@example.com',
        'agreed_to_terms': true,
        'agreed_to_promos': true,
      });
    });
  });

  testWidgets('an e-mail typed without the tick for letters stays here', (
    tester,
  ) async {
    await server.run(() async {
      await show(tester);
      await fillAndLogIn(tester, email: 'new@example.com');
      expect(server.lastBody('updatePatientProfile'), {
        'email': null,
        'agreed_to_terms': true,
        'agreed_to_promos': false,
      });
      expect(loggedIn, 1);
    });
  });

  testWidgets('both texts can be read before agreeing, the code stays typed', (
    tester,
  ) async {
    await server.run(() async {
      await show(tester);
      await tester.enterText(find.byType(TextField).first, testCode);
      for (final (link, heading) in [
        ('Условия использования', 'iLARS не заменяет врача'),
        ('Политика конфиденциальности', 'Кто отвечает за ваши данные'),
      ]) {
        await tester.tap(find.text(link));
        await settle(tester);
        expect(find.text(heading), findsOneWidget);
        await tester.tap(find.byType(BackButton));
        await settle(tester);
      }
      expect(find.text(testCode), findsOneWidget);
      expect(server.requests, isEmpty);
    });
  });

  testWidgets('the stored profile cannot be read: nothing is overwritten', (
    tester,
  ) async {
    server.answers['getPatientProfile'] = http.Response('{}', 503);
    await server.run(() async {
      await show(tester);
      await fillAndLogIn(tester);
      expect(server.to('updatePatientProfile'), isEmpty);
      expect(find.textContaining('Сервер сейчас не отвечает'), findsOneWidget);
      expect(loggedIn, 0);
    });
  });
}
