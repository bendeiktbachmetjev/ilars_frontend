import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter/foundation.dart';
import 'dart:io';

/// How many reminders are planned ahead, one for each evening. Every opening of
/// the app plans them anew, so an active patient never runs out of them. A
/// patient who stops opening the app gets two weeks of reminders, then silence.
/// (iOS keeps at most 64 planned notifications of an app.)
const int reminderDays = 14;

/// The hour of the reminder on the phone's own clock.
const int reminderHour = 19;

class NotificationService {
  NotificationService._internal();
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  /// The plugin's calls run one after another, so two plans never mix.
  final List<Future<void> Function()> _waiting = [];
  bool _busy = false;

  /// Calls are numbered. [_applied] is the newest one that has taken effect;
  /// an older one that was still waiting for the server must not undo it.
  int _lastCall = 0;
  int _applied = 0;

  /// Runs [action] when all earlier ones are done. A failing plugin costs only
  /// the reminders, never the app.
  Future<void> _enqueue(Future<void> Function() action) async {
    _waiting.add(action);
    if (_busy) return;
    _busy = true;
    while (_waiting.isNotEmpty) {
      final next = _waiting.removeAt(0);
      try {
        await _initialize();
        await next();
      } catch (e) {
        debugPrint('[Reminders] $e');
      }
    }
    _busy = false;
  }

  /// Initialize the notification plugin before its first use. Asks for no
  /// permission: see [requestPermission].
  Future<void> _initialize() async {
    if (_initialized) return;

    // Android initialization settings: a white glyph, because Android paints
    // the small icon in one colour
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('ic_notification');

    // iOS initialization settings
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    // Initialize plugin
    await _notificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );
    _initialized = true;
  }

  /// Ask the patient to allow notifications. The phone shows its question only
  /// until it has an answer; after that this just returns.
  Future<void> requestPermission() async {
    try {
      await _requestAndroidPermissions();
      await _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    } catch (e) {
      debugPrint('[Reminders] $e');
    }
  }

  /// Request Android notification permissions (required for Android 13+)
  Future<void> _requestAndroidPermissions() async {
    final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
        _notificationsPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    if (androidImplementation != null) {
      final bool? granted = await androidImplementation.requestNotificationsPermission();
      if (kDebugMode) {
        print('Android notification permission granted: $granted');
      }
    }
  }

  /// Handle notification tap - opens the app
  void _onNotificationTapped(NotificationResponse response) {
    // When notification is tapped, app will open automatically
    // The app is already configured to show HomePage as default
    if (kDebugMode) {
      print('Notification tapped: ${response.payload}');
    }
  }

  /// Plan one reminder for each of the next [reminderDays] evenings, in place
  /// of the old plan. [todayDone] says whether today's questionnaire is filled
  /// (or none is due); null means nobody knows (no network, server error), and
  /// then an existing plan stays as it is.
  Future<void> planReminders({
    required String title,
    required String body,
    required Future<bool?> todayDone,
  }) async {
    final call = ++_lastCall;
    final now = DateTime.now();
    final done = await todayDone;

    await _enqueue(() async {
      if (call < _applied) return;
      if (done != null) {
        _applied = call;
      } else if ((await _notificationsPlugin.pendingNotificationRequests())
          .isNotEmpty) {
        return;
      }

      await _notificationsPlugin.cancelAll();

      final times = plannedReminderTimes(now, todayDone: done ?? false);
      for (final (i, time) in times.indexed) {
        // 19:00 may have passed while the server was asked
        if (!time.isAfter(DateTime.now())) continue;
        await _notificationsPlugin.zonedSchedule(
          i + 1,
          title,
          body,
          // `tz.local` stays UTC in this app (the phone's time zone is never
          // set), so the moment comes from the phone's own DateTime.
          tz.TZDateTime.from(time, tz.UTC),
          NotificationDetails(
            android: AndroidNotificationDetails(
              'daily_reminder',
              // Shown in the phone's settings, so in the patient's language
              title,
              channelDescription: body,
              importance: Importance.high,
              priority: Priority.high,
              showWhen: false,
            ),
            iOS: const DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: true,
              presentSound: true,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    });
  }

  /// Remove every reminder (logout). A plan still waiting for the server is
  /// dropped too.
  Future<void> cancelReminders() {
    _applied = ++_lastCall;
    return _enqueue(_notificationsPlugin.cancelAll);
  }

  /// Check if notification permissions are granted
  Future<bool> arePermissionsGranted() async {
    if (Platform.isAndroid) {
      final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
          _notificationsPlugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      return await androidImplementation?.areNotificationsEnabled() ?? false;
    }
    // For iOS, permissions are managed by the system
    // Return true as iOS will show permission dialog automatically
    return true;
  }
}

/// The next [reminderDays] evenings at [reminderHour] on the phone's own clock:
/// from today, or from tomorrow if that hour has passed or [todayDone] is true.
/// Counted in calendar days, so the hour stays when the clocks change.
List<DateTime> plannedReminderTimes(DateTime now, {required bool todayDone}) {
  final today = DateTime(now.year, now.month, now.day, reminderHour);
  final first = todayDone || !today.isAfter(now) ? 1 : 0;
  return [
    for (var day = first; day < first + reminderDays; day++)
      DateTime(now.year, now.month, now.day + day, reminderHour),
  ];
}
