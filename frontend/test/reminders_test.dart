// The evening reminders as the patient gets them: planned for two weeks ahead,
// also when the app is not opened again; not for a day that is already filled;
// nothing after a logout; and a lost network or a broken plugin never takes
// them away or stops the app.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lars_app/main.dart' as app;
import 'package:lars_app/screens/dashboard/dashboard_screen.dart';
import 'package:lars_app/screens/profile/profile_screen.dart';

import 'support/fake_phone.dart';

const signedIn = <String, Object>{
  'patient_code': 'TEST01',
  'has_seen_health_disclosure': true,
};

/// Not pumpAndSettle: the app has pictures that move for ever.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// 19:00 on [reminders] days in a row, the first one [from] days after today.
List<DateTime> evenings({required int from, int reminders = 14}) {
  final now = DateTime.now();
  return [
    for (var day = from; day < from + reminders; day++)
      DateTime(now.year, now.month, now.day + day, 19),
  ];
}

/// Today's reminder is planned only before 19:00.
int get firstEvening => DateTime.now().hour < 19 ? 0 : 1;

void backToTheApp(WidgetTester tester) {
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

DashboardScreen dashboard(WidgetTester tester) =>
    tester.widget(find.byType(DashboardScreen, skipOffstage: false));
ProfileScreen profile(WidgetTester tester) =>
    tester.widget(find.byType(ProfileScreen, skipOffstage: false));

void main() {
  void onPhone(
    String description,
    Map<String, Object> saved,
    Future<void> Function(WidgetTester, FakePhone) body,
  ) {
    testWidgets(description, (tester) async {
      final phone = FakePhone();
      SharedPreferences.setMockInitialValues(saved);
      await phone.serve(() => body(tester, phone));
    });
  }

  Future<void> openApp(WidgetTester tester) async {
    await tester.pumpWidget(const app.MyApp());
    await settle(tester);
  }

  // The first test on purpose: runApp fails here after another test's frames.
  onPhone('the first screen does not wait for the plugin', signedIn, (
    tester,
    phone,
  ) async {
    final answer = Completer<void>();
    phone.beforeReminderCall = (_) => answer.future;
    app.main();
    await settle(tester);
    expect(find.byType(DashboardScreen), findsOneWidget);
    answer.complete();
    await settle(tester);
    expect(phone.planned.values, evenings(from: firstEvening));
  });

  onPhone('two weeks of reminders are planned', signedIn, (
    tester,
    phone,
  ) async {
    await openApp(tester);
    expect(phone.planned.values, evenings(from: firstEvening));
    expect(phone.title, 'Laikas užpildyti klausimyną');
  });

  onPhone('today is filled: the reminders begin tomorrow', signedIn, (
    tester,
    phone,
  ) async {
    phone.filledToday = true;
    await openApp(tester);
    expect(phone.planned.values, evenings(from: 1));
  });

  onPhone(
    'a submitted questionnaire takes away the reminder of today',
    signedIn,
    (tester, phone) async {
      await openApp(tester);
      phone.filledToday = true;
      dashboard(tester).onQuestionnaireSubmitted!();
      await settle(tester);
      expect(phone.planned.values, evenings(from: 1));
    },
  );

  onPhone(
    'submitted, then the network is gone: still no reminder today',
    signedIn,
    (tester, phone) async {
      await openApp(tester);
      phone.offline = true;
      dashboard(tester).onQuestionnaireSubmitted!();
      await settle(tester);
      expect(phone.planned.values, evenings(from: 1));
    },
  );

  onPhone('no network: the plan stays as it is', signedIn, (
    tester,
    phone,
  ) async {
    phone.filledToday = true;
    await openApp(tester);
    phone.offline = true;
    backToTheApp(tester);
    await settle(tester);
    expect(phone.planned.values, evenings(from: 1));
  });

  onPhone('no network and no plan yet: planned as not filled', signedIn, (
    tester,
    phone,
  ) async {
    phone.offline = true;
    await openApp(tester);
    expect(phone.planned.values, evenings(from: firstEvening));
  });

  onPhone('the reminder of the old version is replaced', signedIn, (
    tester,
    phone,
  ) async {
    phone.planned[1] = evenings(from: 0).first;
    phone.filledToday = true;
    await openApp(tester);
    expect(phone.planned.values, evenings(from: 1));
  });

  onPhone('no patient code: no reminders and no question', {}, (
    tester,
    phone,
  ) async {
    phone.planned[1] = evenings(from: 1).first;
    await openApp(tester);
    expect(phone.planned, isEmpty);
    expect(phone.count('requestNotificationsPermission'), 0);
  });

  onPhone('after a login: one question, then the plan', {}, (
    tester,
    phone,
  ) async {
    await openApp(tester);
    SharedPreferences.setMockInitialValues(signedIn);
    dashboard(tester).onPatientCodeChanged!(); // the form on the first tab
    await settle(tester);
    expect(phone.planned.values, evenings(from: firstEvening));
    backToTheApp(tester);
    await settle(tester);
    expect(phone.count('requestNotificationsPermission'), 1);
  });

  onPhone('after a logout nothing is left', signedIn, (tester, phone) async {
    await openApp(tester);
    expect(phone.planned, isNotEmpty);
    SharedPreferences.setMockInitialValues({});
    profile(tester).onPatientCodeChanged!();
    await settle(tester);
    expect(phone.planned, isEmpty);
  });

  onPhone('a broken plugin does not stop the app', signedIn, (
    tester,
    phone,
  ) async {
    phone.beforeReminderCall = (_) async => throw Exception('broken');
    await openApp(tester);
    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  onPhone('an old answer does not bring back the reminder of today', signedIn, (
    tester,
    phone,
  ) async {
    final slow = Completer<void>();
    phone.beforeAnswer = (_) => slow.future;
    await openApp(tester); // asks, but the answer "not filled" is on its way
    phone.beforeAnswer = null;
    phone.filledToday = true;
    dashboard(tester).onQuestionnaireSubmitted!();
    await settle(tester);
    slow.complete();
    await settle(tester);
    expect(phone.planned.values, evenings(from: 1));
  });

  onPhone('a logout while the server is asked leaves nothing', signedIn, (
    tester,
    phone,
  ) async {
    final slow = Completer<void>();
    phone.beforeAnswer = (_) => slow.future;
    await openApp(tester);
    SharedPreferences.setMockInitialValues({});
    profile(tester).onPatientCodeChanged!();
    await settle(tester);
    slow.complete();
    await settle(tester);
    expect(phone.planned, isEmpty);
  });

  onPhone('two plans at the same moment never mix', signedIn, (
    tester,
    phone,
  ) async {
    await openApp(tester);
    // The first plan is in the middle of its work when the second one starts.
    var slow = true;
    phone.beforeReminderCall = (method) async {
      if (!slow || method != 'zonedSchedule') return;
      slow = false;
      await Future<void>.delayed(const Duration(milliseconds: 300));
    };
    backToTheApp(tester);
    await tester.pump(const Duration(milliseconds: 100));
    phone.filledToday = true;
    dashboard(tester).onQuestionnaireSubmitted!();
    await settle(tester);
    expect(phone.planned.values, evenings(from: 1));
  });

  onPhone('a server that never answers counts as no network', signedIn, (
    tester,
    phone,
  ) async {
    phone.beforeAnswer = (_) => Completer<void>().future;
    await openApp(tester);
    expect(phone.planned, isEmpty);
    await tester.pump(const Duration(seconds: 30));
    await settle(tester);
    expect(phone.planned.values, evenings(from: firstEvening));
  });
}
