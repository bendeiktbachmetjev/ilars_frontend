// What the reminder and step plugins need on Android but do not add
// themselves. Without it nothing fails and nothing is logged: the reminders
// and the steps just never come.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lars_app/services/notification_service.dart';

import 'support/fake_phone.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const main = 'android/app/src/main';
  final manifest = File('$main/AndroidManifest.xml').readAsStringSync();

  test('planned reminders are shown, also after a restart of the phone', () {
    const plugin = 'com.dexterous.flutterlocalnotifications';
    for (final part in [
      '$plugin.ScheduledNotificationReceiver',
      '$plugin.ScheduledNotificationBootReceiver',
      'android.permission.RECEIVE_BOOT_COMPLETED',
      'android.intent.action.BOOT_COMPLETED',
      'android.intent.action.MY_PACKAGE_REPLACED',
    ]) {
      expect(manifest, contains('"$part"'));
    }
    // The release build must not strip the types of the stored plan.
    expect(
      File('android/app/proguard-rules.pro').readAsStringSync(),
      contains('com.google.gson.reflect.TypeToken'),
    );
  });

  test(
    'the icon named in Dart is there and stays in the release build',
    () async {
      final phone = FakePhone();
      await NotificationService().cancelReminders();
      final icon = (phone.arguments['initialize'] as Map)['defaultIcon'];
      for (final size in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']) {
        expect(File('$main/res/drawable-$size/$icon.png').existsSync(), isTrue);
      }
      expect(
        File('$main/res/raw/keep.xml').readAsStringSync(),
        contains('@drawable/$icon'),
      );
    },
  );

  test('Health Connect can ask for the steps', () {
    for (final part in [
      'android.permission.health.READ_STEPS',
      'androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE',
      'android.intent.action.VIEW_PERMISSION_USAGE',
      'com.google.android.apps.healthdata',
    ]) {
      expect(manifest, contains('"$part"'));
    }
    expect(
      File(
        '$main/kotlin/com/example/lars_app/MainActivity.kt',
      ).readAsStringSync(),
      contains('MainActivity : FlutterFragmentActivity()'),
    );
  });
}
