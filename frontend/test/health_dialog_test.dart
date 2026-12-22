// The explanation before the phone asks for the step data: in the patient's
// language, with the name of the phone's own health store, only for a
// signed-in patient, and never two of them at once.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lars_app/l10n/app_localizations.dart';
import 'package:lars_app/main.dart';
import 'package:lars_app/screens/dashboard/dashboard_screen.dart';

import 'support/fake_phone.dart';

const signedIn = <String, Object>{'patient_code': 'TEST01'};

/// Not pumpAndSettle: the app has pictures that move for ever.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> openApp(
  WidgetTester tester, {
  required Map<String, Object> saved,
  Locale locale = const Locale('en'),
}) async {
  SharedPreferences.setMockInitialValues(saved);
  tester.platformDispatcher.localesTestValue = [locale];
  tester.platformDispatcher.localeTestValue = locale;
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(const MyApp());
  await settle(tester);
}

void main() {
  final dialog = find.byType(AlertDialog);

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets(
      'in the language of the phone: ${locale.languageCode}',
      (tester) async {
        final phone = FakePhone();
        await phone.serve(() async {
          await openApp(tester, saved: signedIn, locale: locale);
          final (source, other) = defaultTargetPlatform == TargetPlatform.iOS
              ? ('Apple Health', 'Health Connect')
              : ('Health Connect', 'Apple Health');
          final l10n = lookupAppLocalizations(locale);
          expect(find.text(l10n.healthDialogTitle), findsOneWidget);
          expect(find.text(l10n.healthDialogBody(source)), findsOneWidget);
          expect(find.textContaining(other), findsNothing);
          // Nothing is read before the patient has seen the explanation.
          expect(phone.requests, isNot(contains('/getStepsSyncInfo')));

          await tester.tap(find.text(l10n.healthDialogOk));
          await settle(tester);
          expect(dialog, findsNothing);
          expect(phone.requests, contains('/getStepsSyncInfo'));
        });
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.iOS,
      }),
    );
  }

  testWidgets('without a patient code nothing opens; after a login it does', (
    tester,
  ) async {
    await FakePhone().serve(() async {
      await openApp(tester, saved: {});
      expect(dialog, findsNothing);

      SharedPreferences.setMockInitialValues(signedIn);
      tester
          .widget<DashboardScreen>(find.byType(DashboardScreen))
          .onPatientCodeChanged!();
      await settle(tester);
      expect(dialog, findsOneWidget);
    });
  });

  testWidgets('coming back to the app opens no second one', (tester) async {
    await FakePhone().serve(() async {
      await openApp(tester, saved: signedIn);
      expect(dialog, findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(dialog, findsOneWidget);

      await tester.tap(find.byType(TextButton).last);
      await settle(tester);
      expect(dialog, findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(dialog, findsNothing);
    });
  });

  testWidgets('it waits until the question about reminders is answered', (
    tester,
  ) async {
    final phone = FakePhone();
    await phone.serve(() async {
      phone.beforeReminderCall = (method) async {
        if (method == 'requestNotificationsPermission') {
          await Future<void>.delayed(const Duration(seconds: 5));
        }
      };
      await openApp(tester, saved: signedIn);
      expect(dialog, findsNothing);
      await tester.pump(const Duration(seconds: 5));
      await settle(tester);
      expect(dialog, findsOneWidget);
    });
  });
}
