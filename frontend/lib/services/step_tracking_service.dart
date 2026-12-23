import 'package:flutter/foundation.dart';
import 'package:health/health.dart';
import 'api_service.dart';

/// Reads daily step counts from Apple Health / Health Connect
/// and sends them to the backend.
///
/// Sync range is determined by the backend (GET /getStepsSyncInfo),
/// so there is no local cache to manage.
class StepTrackingService {
  @visibleForTesting
  StepTrackingService();
  static final StepTrackingService instance = StepTrackingService();

  final _health = Health();
  bool _authorized = false;
  bool _asked = false;
  bool _syncing = false;
  bool _syncAgain = false;

  /// Whether the steps may be read. Asks the patient at most once per app
  /// start: closing the question brings the app back to the front, which starts
  /// the next sync, so a refused question would come back for ever.
  Future<bool> requestPermission() async {
    final types = [HealthDataType.STEPS];
    final permissions = [HealthDataAccess.READ];

    try {
      // Android knows if it was allowed before; an iPhone never tells (null).
      if (await _health.hasPermissions(types, permissions: permissions) ==
          true) {
        _authorized = true;
        return true;
      }
      if (_asked) return false;
      _asked = true;

      debugPrint('[Steps] Requesting HealthKit authorization...');
      final ok = await _health.requestAuthorization(types, permissions: permissions);
      _authorized = ok;
      debugPrint('[Steps] Authorization result: $ok');
      return ok;
    } catch (e) {
      debugPrint('[Steps] Authorization error: $e');
      _authorized = false;
      return false;
    }
  }

  /// Sync steps from the backend-determined start date up to yesterday. True
  /// if there were any to send.
  /// Never two at once: a call during a sync starts one more after it, because
  /// the patient code may have changed.
  Future<bool> syncSteps() async {
    _syncAgain = true;
    if (_syncing) return false;
    _syncing = true;
    var sent = false;
    try {
      while (_syncAgain) {
        _syncAgain = false;
        if (await _syncOnce()) sent = true;
      }
    } finally {
      _syncing = false;
    }
    return sent;
  }

  Future<bool> _syncOnce() async {
    debugPrint('[Steps] syncSteps called (authorized=$_authorized)');

    final api = ApiService();
    final patientCode = await api.getPatientCode();
    if (patientCode == null || patientCode.isEmpty) {
      debugPrint('[Steps] No patient code — aborting sync');
      return false;
    }

    // Only request Health Connect permission when we know we can actually use the data
    // (i.e. patientCode exists). This keeps the permission flow aligned with app functionality.
    if (!_authorized) {
      final ok = await requestPermission();
      if (!ok) {
        debugPrint('[Steps] Not authorized — aborting sync');
        return false;
      }
    }

    // Ask backend for the start date
    final DateTime startDate;
    try {
      final syncInfo = await api.getStepsSyncInfo(patientCode: patientCode);
      final raw = syncInfo['start_date'] as String?;
      if (raw == null) {
        debugPrint('[Steps] Backend returned no start_date — aborting');
        return false;
      }
      startDate = DateTime.parse(raw);
      debugPrint('[Steps] Backend says sync from: $raw');
    } catch (e) {
      debugPrint('[Steps] Failed to get sync info: $e');
      return false;
    }

    final days = stepDaysToSync(startDate, DateTime.now());
    if (days.isEmpty) {
      debugPrint('[Steps] Already up to date (start=$startDate)');
      return false;
    }

    debugPrint('[Steps] Range: ${days.first} → ${days.last}');

    final entries = <Map<String, dynamic>>[];

    for (final current in days) {
      final nextDay = DateTime(current.year, current.month, current.day + 1);
      final dayEnd = nextDay.subtract(const Duration(milliseconds: 1));

      try {
        final totalSteps = await _health.getTotalStepsInInterval(current, dayEnd);
        debugPrint('[Steps] $current → $totalSteps steps');
        if (totalSteps != null && totalSteps > 0) {
          final dateStr =
              '${current.year}-${current.month.toString().padLeft(2, '0')}-${current.day.toString().padLeft(2, '0')}';
          entries.add({
            'step_date': dateStr,
            'step_count': totalSteps,
          });
        }
      } catch (e) {
        debugPrint('[Steps] Error reading day $current: $e');
      }
    }

    debugPrint('[Steps] Collected ${entries.length} day(s) with step data');
    if (entries.isEmpty) {
      debugPrint('[Steps] No step data to send — done');
      return false;
    }

    try {
      debugPrint('[Steps] Sending ${entries.length} entries to backend...');
      final response = await api.sendSteps(patientCode: patientCode, steps: entries);
      debugPrint('[Steps] Backend response: ${response.statusCode} ${response.body}');
      return true;
    } catch (e) {
      debugPrint('[Steps] Send error: $e');
      return false;
    }
  }
}

/// The days from [start] to yesterday, each as its local midnight. Counted in
/// calendar days: when the clocks change a day has 23 or 25 hours, so adding
/// 24 hours would move all later days off midnight.
List<DateTime> stepDaysToSync(DateTime start, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final days = <DateTime>[];
  var day = DateTime(start.year, start.month, start.day);
  while (day.isBefore(today)) {
    days.add(day);
    day = DateTime(day.year, day.month, day.day + 1);
  }
  return days;
}
