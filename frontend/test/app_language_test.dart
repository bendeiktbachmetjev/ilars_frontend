// The app is in Lithuanian whatever language the phone is in, reminders too,
// until the patient chooses another one in the profile. That choice stays.
// Invented data only.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lars_app/l10n/app_localizations.dart';
import 'package:lars_app/main.dart' as app;
import 'package:lars_app/services/app_language.dart';

import 'support/fake_phone.dart';
import 'support/fake_server.dart' show settle;

const signedIn = <String, Object>{
  'patient_code': 'TEST01',
  'has_seen_health_disclosure': true,
};

final lt = lookupAppLocalizations(const Locale('lt'));
final ru = lookupAppLocalizations(const Locale('ru'));

void main() {
  /// Starts the app as the phone does, with what it has [saved] before.
  Future<void> openApp(
    WidgetTester tester, {
    Map<String, Object>? saved,
    Locale phoneLanguage = const Locale('en', 'US'),
  }) async {
    if (saved != null) SharedPreferences.setMockInitialValues(saved);
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.localesTestValue = [phoneLanguage];
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(const SizedBox()); // the app was closed
    await loadAppLanguage();
    await tester.pumpWidget(const app.MyApp());
    await settle(tester);
  }

  // The first test on purpose: runApp fails here after another test's frames.
  testWidgets('the first screen is in the chosen language already', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'language': 'ru'});
    await FakePhone().serve(() async {
      app.main();
      await tester.pump();
      expect(find.text(ru.dashboard), findsOneWidget);
      await settle(tester);
      expect(find.text(ru.logIn), findsOneWidget);
    });
  });

  for (final phoneLanguage in const [
    Locale('en', 'US'),
    Locale('ru', 'LT'),
    Locale('lt', 'LT'),
    Locale('pl', 'PL'),
  ]) {
    testWidgets('a phone in $phoneLanguage: the app and its reminders are in '
        'Lithuanian', (tester) async {
      final phone = FakePhone();
      await phone.serve(() async {
        await openApp(tester, saved: {}, phoneLanguage: phoneLanguage);
        expect(find.text(lt.logIn), findsOneWidget);

        await openApp(tester, saved: signedIn, phoneLanguage: phoneLanguage);
        expect(find.text(lt.fillItNow), findsOneWidget);
        expect(phone.planned, isNotEmpty);
        expect(phone.title, lt.notificationTitle);
      });
    });
  }

  testWidgets('another language is chosen in the profile and stays', (
    tester,
  ) async {
    final phone = FakePhone();
    await phone.serve(() async {
      await openApp(tester, saved: signedIn);
      await tester.tap(find.text(lt.profile));
      await settle(tester);
      await tester.tap(find.text('Русский'));
      await settle(tester);
      expect(find.text(ru.profile), findsOneWidget);
      expect(find.text(lt.profile), findsNothing);
      expect(phone.title, ru.notificationTitle);

      await openApp(tester);
      expect(find.text(ru.fillItNow), findsOneWidget);

      await tester.tap(find.text(ru.profile));
      await settle(tester);
      await tester.tap(find.text(ru.logout));
      await settle(tester);
      await openApp(tester);
      expect(find.text(ru.logIn), findsOneWidget);

      await tester.tap(find.text(ru.profile));
      await settle(tester);
      await tester.tap(find.text('Lietuvių'));
      await settle(tester);
      await openApp(tester);
      expect(find.text(lt.logIn), findsOneWidget);
    });
  });

  testWidgets('after a change the words of a failure are not the old ones', (
    tester,
  ) async {
    final phone = FakePhone()..offline = true;
    await phone.serve(() async {
      await openApp(tester, saved: signedIn);
      expect(find.text(lt.errorNoConnection), findsOneWidget);
      await tester.tap(find.text(lt.profile));
      await settle(tester);
      await tester.tap(find.text('Русский'));
      await settle(tester);
      for (final tab in [ru.dashboard, ru.diary]) {
        await tester.tap(find.text(tab));
        await settle(tester);
        expect(find.text(ru.errorNoConnection), findsOneWidget);
      }
    });
  });
}
