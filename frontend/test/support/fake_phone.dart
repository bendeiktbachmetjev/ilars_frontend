import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A phone and a server that exist only in the test. The phone remembers what
/// the app asks the reminder and step plugins to do. Fictional data only.
class FakePhone {
  FakePhone() {
    _answer('dexterous.com/flutter/local_notifications', _onReminders);
    _answer('flutter_health', _onHealth);
  }

  /// The planned reminders: id and moment on the phone's own clock.
  final planned = <int, DateTime>{};

  /// The words of the last planned reminder.
  String? title;

  /// Every call to the two plugins, in order, and what the last one of each
  /// kind said.
  final calls = <String>[];
  final arguments = <String, Object?>{};

  /// What the reminder plugin does before it answers: wait, or fail.
  Future<void> Function(String method)? beforeReminderCall;

  /// Local days with steps, and whether the app may read them.
  final steps = <DateTime, int>{};
  bool? mayReadSteps = true;

  /// What the patient answers when asked for the steps.
  Future<bool> Function() onAskForSteps = () async => true;

  /// The intervals the app read, and what it sent to the server.
  final readIntervals = <(DateTime, DateTime)>[];
  final sentSteps = <String, int>{};

  /// The server: no network, today's answer, first day of steps to send.
  bool offline = false;
  bool filledToday = false;
  String? stepsFrom;
  final requests = <String>[];
  String? lastCode;
  int atOnce = 0;
  int mostAtOnce = 0;

  /// What happens between a request and its answer, e.g. a slow network.
  Future<void> Function(String path)? beforeAnswer;

  /// Runs [body] with every request answered by this fake server.
  Future<T> serve<T>(Future<T> Function() body) =>
      http.runWithClient(body, () => MockClient(_onRequest));

  int count(String call) => calls.where((c) => c == call).length;

  void _answer(String channel, Future<Object?> Function(MethodCall) handler) {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(MethodChannel(channel), handler);
    addTearDown(
      () => messenger.setMockMethodCallHandler(MethodChannel(channel), null),
    );
  }

  Future<Object?> _onReminders(MethodCall call) async {
    calls.add(call.method);
    arguments[call.method] = call.arguments;
    await beforeReminderCall?.call(call.method);
    switch (call.method) {
      case 'zonedSchedule':
        final args = call.arguments as Map;
        if (args['timeZoneName'] != 'UTC') throw StateError('not in UTC');
        title = args['title'] as String;
        planned[args['id'] as int] = DateTime.parse(
          '${args['scheduledDateTime']}Z',
        ).toLocal();
      case 'cancel':
        final args = call.arguments;
        planned.remove(args is Map ? args['id'] : args);
      case 'cancelAll':
        planned.clear();
      case 'pendingNotificationRequests':
        return [
          for (final id in planned.keys)
            {'id': id, 'title': title, 'body': '', 'payload': ''},
        ];
    }
    return true;
  }

  Future<Object?> _onHealth(MethodCall call) async {
    calls.add(call.method);
    switch (call.method) {
      case 'hasPermissions':
        return mayReadSteps;
      case 'requestAuthorization':
        return onAskForSteps();
      case 'getTotalStepsInInterval':
        final args = call.arguments as Map;
        final from = DateTime.fromMillisecondsSinceEpoch(args['startTime']);
        final to = DateTime.fromMillisecondsSinceEpoch(args['endTime']);
        readIntervals.add((from, to));
        return steps[from];
    }
    return null;
  }

  Future<http.Response> _onRequest(http.Request request) async {
    final path = request.url.path;
    requests.add(path);
    lastCode = request.headers['X-Patient-Code'];
    if (offline) throw http.ClientException('no network');
    final filled = filledToday; // the answer is older than its arrival
    if (++atOnce > mostAtOnce) mostAtOnce = atOnce;
    await beforeAnswer?.call(path);
    atOnce--;
    if (path == '/sendSteps') {
      stepsFrom = null; // from now on: all sent, the next first day is today
      for (final day in jsonDecode(request.body)['steps'] as List) {
        sentSteps[day['step_date'] as String] = day['step_count'] as int;
      }
    }
    final now = DateTime.now();
    return http.Response(
      jsonEncode({
        'status': 'ok',
        'questionnaire_type': filled ? null : 'daily',
        'is_today_filled': filled,
        'today_filled_type': filled ? 'daily' : null,
        'start_date':
            stepsFrom ??
            DateTime(now.year, now.month, now.day).toString().substring(0, 10),
        for (final part in ['daily', 'weekly', 'monthly', 'eq5d5l', 'steps'])
          part: <Object>[],
      }),
      200,
    );
  }
}
