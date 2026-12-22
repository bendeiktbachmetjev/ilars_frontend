// The reminders on an iPhone. A file of its own: the plugin settles on a
// platform when it is first used.

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lars_app/main.dart';
import 'package:lars_app/screens/dashboard/dashboard_screen.dart';

import 'support/fake_phone.dart';

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets(
    'the question about notifications comes after the login, then the plan',
    (tester) async {
      final phone = FakePhone();
      SharedPreferences.setMockInitialValues({});
      await phone.serve(() async {
        await tester.pumpWidget(const MyApp());
        await settle(tester);
        final start = phone.arguments['initialize'] as Map;
        for (final kind in ['Alert', 'Badge', 'Sound']) {
          expect(start['request${kind}Permission'], isFalse);
        }
        expect(phone.count('requestPermissions'), 0);

        SharedPreferences.setMockInitialValues({
          'patient_code': 'TEST01',
          'has_seen_health_disclosure': true,
        });
        tester
            .widget<DashboardScreen>(find.byType(DashboardScreen))
            .onPatientCodeChanged!();
        await settle(tester);
        expect(phone.count('requestPermissions'), 1);
        final question = phone.arguments['requestPermissions'] as Map;
        for (final kind in ['alert', 'badge', 'sound']) {
          expect(question[kind], isTrue);
        }
        expect(phone.planned, hasLength(14));
        expect({for (final time in phone.planned.values) time.hour}, {19});
      });
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
