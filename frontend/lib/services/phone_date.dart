import 'package:flutter/foundation.dart';

/// The phone's clock. Only tests replace it.
@visibleForTesting
DateTime Function() phoneClock = DateTime.now;

/// The phone's calendar date as YYYY-MM-DD: the patient's own "today".
String phoneDate() {
  final now = phoneClock();
  final month = now.month.toString().padLeft(2, '0');
  final day = now.day.toString().padLeft(2, '0');
  return '${now.year}-$month-$day';
}

/// How much of this day is left on the phone.
Duration untilPhoneMidnight() {
  final now = phoneClock();
  return DateTime(now.year, now.month, now.day + 1).difference(now);
}
