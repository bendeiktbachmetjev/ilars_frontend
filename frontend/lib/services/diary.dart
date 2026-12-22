import 'package:flutter/foundation.dart';

import 'api_service.dart';
import 'phone_date.dart';

/// Answers of one daily questionnaire under the server's column names.
typedef DailyAnswers = Map<String, dynamic>;

/// A date of the server or the phone (YYYY-MM-DD). Every day of the diary is
/// written as a midnight in UTC, where all of them have 24 hours, so that days
/// can be counted.
DateTime _day(String date) => DateTime.parse('${date}T00Z');

/// The phone's own day.
DateTime diaryToday() => _day(phoneDate());

/// The patient's own answers and steps of the last year, by day.
class DiaryData {
  DiaryData.fromJson(Map<String, dynamic> json)
    : daily = _byDay(json['daily'], (row) => row),
      weekly = _days(json['weekly']),
      lars = _byDay(json['weekly'], (row) => row['total_score'] as num?),
      monthly = _days(json['monthly']),
      eq5d5l = _days(json['eq5d5l']),
      steps = _byDay(json['steps'], (row) => row['step_count'] as num?);

  final Map<DateTime, DailyAnswers> daily;

  /// When the other questionnaires were filled in.
  final Set<DateTime> weekly;
  final Set<DateTime> monthly;
  final Set<DateTime> eq5d5l;

  /// The totals of the weekly ones.
  final Map<DateTime, num> lars;

  final Map<DateTime, num> steps;

  /// Whether a questionnaire was filled in on [day].
  bool isFilled(DateTime day) =>
      daily.containsKey(day) ||
      weekly.contains(day) ||
      monthly.contains(day) ||
      eq5d5l.contains(day);

  DateTime? get lastFilled {
    final filled = [...daily.keys, ...weekly, ...monthly, ...eq5d5l];
    return filled.isEmpty
        ? null
        : filled.reduce((a, b) => b.isAfter(a) ? b : a);
  }

  /// The day the diary ends with: today, or the day after for answers that were
  /// saved farther east than the phone is now.
  DateTime get lastDay {
    final today = diaryToday();
    final last = lastFilled;
    return last != null && last.isAfter(today) ? last : today;
  }

  /// [rows] of the server, oldest first, without those that have no value.
  static Map<DateTime, T> _byDay<T extends Object>(
    dynamic rows,
    T? Function(Map<String, dynamic> row) read,
  ) => {
    for (final Map<String, dynamic> row in rows as List)
      if (read(row) case final value?) _day(row['date'] as String): value,
  };

  static Set<DateTime> _days(dynamic rows) =>
      _byDay(rows, (_) => true).keys.toSet();
}

/// The diary on the phone: loaded once for Home and for the diary's own tab.
class Diary extends ChangeNotifier {
  /// Null until it is loaded, and when nobody is logged in.
  DiaryData? data;

  /// Why the last load failed. Until one succeeds, [data] may be out of date.
  Object? problem;
  bool loading = false;

  /// The day the patient chose to read; null is the last filled one.
  DateTime? chosenDay;

  String? _patientCode; // whose diary it is; null before the first load
  bool get loggedOut => _patientCode == '';

  // Each load gets a number; only the newest one may change the diary.
  int _loadNumber = 0;
  bool _disposed = false;

  void choose(DateTime day) {
    chosenDay = day;
    notifyListeners();
  }

  /// A questionnaire was sent. Its day is marked at once and is the one to read
  /// now. The answers come from the server: no older ones stand there meanwhile.
  Future<void> addToday(String questionnaire) {
    final today = diaryToday();
    switch (questionnaire) {
      case 'daily':
        data?.daily[today] = {};
      case 'weekly':
        data?.weekly.add(today);
        data?.lars.remove(today);
      case 'monthly':
        data?.monthly.add(today);
      case 'eq5d5l':
        data?.eq5d5l.add(today);
    }
    chosenDay = null;
    return refresh();
  }

  /// The diary of the same patient stays meanwhile, and also if this fails.
  Future<void> refresh() async {
    final number = ++_loadNumber;
    bool isOld() => _disposed || number != _loadNumber;
    try {
      final api = ApiService();
      final code = await api.getPatientCode() ?? '';
      if (isOld()) return;
      if (code != _patientCode) {
        _patientCode = code;
        data = null;
        problem = null;
        chosenDay = null;
      }
      loading = !loggedOut;
      notifyListeners();
      if (loggedOut) return;

      final loaded = DiaryData.fromJson(await api.getDiary(patientCode: code));
      if (isOld()) return;
      data = loaded;
      problem = null;
    } catch (e) {
      if (isOld()) return;
      problem = e;
    }
    loading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
