import 'package:flutter_test/flutter_test.dart';
import 'package:lars_app/services/notification_service.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  test('before 19:00 the first reminder is today at 19:00', () {
    expect(
      plannedReminderTimes(
        DateTime(2026, 11, 14, 8, 30),
        todayDone: false,
      ).first,
      DateTime(2026, 11, 14, 19),
    );
  });

  test('from 19:00 on the first reminder is tomorrow at 19:00', () {
    for (final (now, first) in [
      (DateTime(2026, 11, 14, 19), DateTime(2026, 11, 15, 19)),
      (DateTime(2026, 11, 14, 21, 5), DateTime(2026, 11, 15, 19)),
      (DateTime(2026, 11, 30, 23, 59), DateTime(2026, 12, 1, 19)),
    ]) {
      expect(plannedReminderTimes(now, todayDone: false).first, first);
    }
  });

  test('a filled day gets no reminder', () {
    expect(
      plannedReminderTimes(
        DateTime(2026, 11, 14, 8, 30),
        todayDone: true,
      ).first,
      DateTime(2026, 11, 15, 19),
    );
  });

  test('one reminder on each of 14 days in a row, also over the new year', () {
    for (final todayDone in [true, false]) {
      final times = plannedReminderTimes(
        DateTime(2026, 12, 22, 12),
        todayDone: todayDone,
      );
      final first = todayDone ? 23 : 22;
      expect(times, [
        for (var i = 0; i < 14; i++) DateTime(2026, 12, first + i, 19),
      ]);
    }
  });

  test('19:00 stays 19:00 across the summer-time change', () {
    // Lithuania moves the clock on the last Sunday of March and October, the
    // US on the second Sunday of March and the first Sunday of November.
    for (final now in [
      DateTime(2027, 3, 1, 20),
      DateTime(2027, 3, 20, 20),
      DateTime(2026, 10, 20, 20),
      DateTime(2026, 10, 28, 20),
    ]) {
      final times = plannedReminderTimes(now, todayDone: false);
      for (final (i, time) in times.indexed) {
        expect(time.hour, 19);
        final day = DateTime.utc(now.year, now.month, now.day + 1 + i);
        expect((time.month, time.day), (day.month, day.day));
      }
    }
  });

  test(
    'the scheduled moment is 19:00 on the phone, whatever its time zone',
    () {
      // The notification plugin gets the time as a UTC moment; it must be the
      // same moment as 19:00 on this machine's clock (run the tests with TZ=
      // set to other zones to check them too).
      for (final local in plannedReminderTimes(
        DateTime.now(),
        todayDone: false,
      )) {
        final scheduled = tz.TZDateTime.from(local, tz.UTC);
        expect(scheduled.isAtSameMomentAs(local), isTrue);
        final onThePhone = DateTime.fromMillisecondsSinceEpoch(
          scheduled.millisecondsSinceEpoch,
        );
        expect(onThePhone.hour, 19);
      }
    },
  );
}
