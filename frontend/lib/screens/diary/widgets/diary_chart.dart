import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../../services/diary.dart';
import '../../../theme/apple_style.dart';
import '../../../widgets/segmented_control.dart';
import 'diary_chart_painter.dart';

enum DiaryPeriod {
  week(7),
  month(30),
  threeMonths(90),
  sixMonths(180),
  year(365);

  const DiaryPeriod(this.days);

  /// The last of them is the last day of the diary.
  final int days;
}

/// The chart of the diary under the choice of its period. A tap, or a finger
/// that slides along the days, chooses the day to read.
class DiaryChart extends StatelessWidget {
  const DiaryChart({
    super.key,
    required this.data,
    required this.period,
    required this.chosenDay,
    required this.onPeriod,
    required this.onDay,
  });

  final DiaryData data;
  final DiaryPeriod period;
  final DateTime chosenDay;
  final ValueChanged<DiaryPeriod> onPeriod;
  final ValueChanged<DateTime> onDay;

  /// Days to name under the chart, newest first.
  List<(DateTime, String)> _ticks(DateTime lastDay, String locale) {
    final days = [
      for (var ago = 0; ago < period.days; ago++)
        lastDay.subtract(Duration(days: ago)),
    ];
    final (List<DateTime> marked, DateFormat format) = switch (period) {
      DiaryPeriod.week => (days, DateFormat.E(locale)),
      // Not the last day: its name would not fit under the last bar.
      DiaryPeriod.month => (
        [for (var i = 2; i < days.length; i += 7) days[i]],
        // The short Lithuanian form, "12-14", would look like a range.
        locale == 'lt' ? DateFormat('MMM d', locale) : DateFormat.MMMd(locale),
      ),
      // The name of a month stands under its middle.
      _ => (
        [
          for (final day in days)
            if (day.day == 15) day,
        ],
        DateFormat('LLL', locale),
      ),
    };
    return [
      for (final day in marked)
        (day, toBeginningOfSentenceCase(format.format(day))),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final lastDay = data.lastDay;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(end: period.index.toDouble()),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          builder: (context, position, _) => SegmentedControl(
            segments: [
              (null, l10n.weekly),
              (null, l10n.monthly),
              (null, l10n.threeMonths),
              (null, l10n.sixMonths),
              (null, l10n.yearly),
            ],
            position: position,
            onSelected: (index) => onPeriod(DiaryPeriod.values[index]),
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final chart = DiaryChartPainter(
              data: data,
              lastDay: lastDay,
              dayCount: period.days,
              chosenDay: chosenDay,
              names: (
                stool: l10n.stool,
                night: l10n.atNight,
                urgent: l10n.urgently,
                leakage: l10n.leakage,
                lars: 'LARS',
                steps: l10n.steps,
              ),
              ticks: _ticks(lastDay, l10n.localeName),
              labelStyle: DefaultTextStyle.of(context).style
                  .merge(AppleStyle.note)
                  .copyWith(fontSize: 12, height: 1.2),
              textScaler: MediaQuery.textScalerOf(context),
              width: constraints.maxWidth,
            );
            void touch(Offset position) => onDay(chart.dayAt(position.dx));
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              // The card below reads out one day after another.
              excludeFromSemantics: true,
              onTapUp: (details) => touch(details.localPosition),
              onHorizontalDragUpdate: (details) => touch(details.localPosition),
              child: CustomPaint(
                size: Size(constraints.maxWidth, chart.height),
                painter: chart,
              ),
            );
          },
        ),
      ],
    );
  }
}
