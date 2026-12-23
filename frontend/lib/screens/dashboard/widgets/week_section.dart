import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../../services/diary.dart';
import '../../../theme/apple_style.dart';
import '../../../widgets/fitted_text.dart';
import '../../../widgets/form/questionnaire_scaffold.dart';
import '../../../widgets/late_spinner.dart';
import '../../diary/widgets/diary_problem.dart';

/// "My week" on Home: which of the last seven days are filled in and, below
/// them, the week in the patient's own numbers. It only repeats the answers:
/// no advice, no better or worse.
class WeekSection extends StatelessWidget {
  const WeekSection({
    super.key,
    required this.diary,
    required this.homeFailed,
    required this.onOpenDiary,
  });

  final Diary diary;

  /// Home itself says that something went wrong, and has the button to try
  /// again. No need to say it twice.
  final bool homeFailed;

  /// On the day that was tapped, if it was one.
  final void Function([DateTime? day]) onOpenDiary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ListenableBuilder(
      listenable: diary,
      builder: (context, _) {
        final data = diary.data;
        final bool failed = data == null && diary.problem != null;
        if (failed && homeFailed) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4),
              // A Wrap lets the link drop under the title at large text sizes.
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Semantics(
                    header: true,
                    child: FittedText(l10n.myWeek, style: AppleStyle.title),
                  ),
                  TextButton(
                    onPressed: onOpenDiary,
                    style: TextButton.styleFrom(
                      foregroundColor: AppleStyle.accent,
                      padding: const EdgeInsets.only(right: 2),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(l10n.diary),
                        const Icon(Icons.chevron_right_rounded, size: 24),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (failed)
              DiaryProblem(diary)
            else
              FormCard(
                children: data == null
                    ? const [
                        // As high as a week, so that nothing jumps.
                        SizedBox(
                          height: 220,
                          child: Center(child: LateSpinner()),
                        ),
                      ]
                    : _week(l10n, data),
              ),
          ],
        );
      },
    );
  }

  List<Widget> _week(AppLocalizations l10n, DiaryData data) {
    final lastDay = data.lastDay;
    final days = [
      for (var ago = 6; ago >= 0; ago--) lastDay.subtract(Duration(days: ago)),
    ];
    final answers = [for (final day in days) ?data.daily[day]];
    final stools = [for (final a in answers) ?a['stool_count'] as int?];
    final nights = [for (final a in answers) ?a['night_stools'] as String?];
    final steps = [for (final day in days) ?data.steps[day]];

    return [
      _Days(days: days, data: data, onTap: onOpenDiary),
      if (stools.isNotEmpty) _stool(l10n, stools),
      if (nights.isNotEmpty)
        _Fact(
          l10n.nightsWithoutStool,
          '${nights.where((answer) => answer == 'No').length}',
          l10n.outOf(nights.length),
        ),
      if (!days.any(data.isFilled))
        Text(l10n.answersAppearHere, style: AppleStyle.detail),
      if (steps.isNotEmpty)
        _Fact(
          l10n.steps,
          NumberFormat.decimalPattern(l10n.localeName).format(_average(steps)),
          l10n.aDay,
        ),
    ];
  }

  Widget _stool(AppLocalizations l10n, List<int> counts) {
    final least = counts.reduce(math.min);
    final most = counts.reduce(math.max);
    return _Fact(
      l10n.stool,
      least == most ? '$most' : '$least–$most',
      l10n.timesADay(most),
    );
  }

  /// Rounded: an average to the last step would only look exact.
  static int _average(List<num> steps) {
    final average = steps.reduce((a, b) => a + b) / steps.length;
    final unit = average < 1000 ? 10 : 100;
    return (average / unit).round() * unit;
  }
}

/// One line of the week: what, and its number with small words after it.
class _Fact extends StatelessWidget {
  const _Fact(this.label, this.number, this.unit);

  final String label;
  final String number;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      // A Wrap lets the number drop under its label at large text sizes.
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        children: [
          FittedText(label, style: AppleStyle.body),
          Text.rich(
            style: AppleStyle.detail,
            TextSpan(
              children: [
                TextSpan(text: number, style: AppleStyle.number),
                TextSpan(text: ' $unit'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The seven days, each with a mark for its questionnaire. A tap opens the
/// diary on that day.
class _Days extends StatelessWidget {
  const _Days({required this.days, required this.data, required this.onTap});

  final List<DateTime> days;
  final DiaryData data;
  final ValueChanged<DateTime> onTap;

  static final TextStyle _nameStyle = AppleStyle.note.copyWith(
    fontSize: 13,
    height: 1.2,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final name = DateFormat.E(l10n.localeName);
    final fullDate = DateFormat.MMMMEEEEd(l10n.localeName);
    final today = diaryToday();
    return Material(
      type: MaterialType.transparency,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final names = [
            for (final day in days) toBeginningOfSentenceCase(name.format(day)),
          ];
          final double nameSize = fittingFontSize(
            context,
            names,
            _nameStyle.copyWith(fontWeight: FontWeight.w700),
            constraints.maxWidth / days.length - 2,
          );
          return Row(
            children: [
              for (final (i, day) in days.indexed)
                Expanded(
                  child: _day(
                    name: names[i],
                    nameSize: nameSize,
                    fullDate: fullDate.format(day),
                    day: day,
                    isToday: day == today,
                    l10n: l10n,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _day({
    required String name,
    required double nameSize,
    required String fullDate,
    required DateTime day,
    required bool isToday,
    required AppLocalizations l10n,
  }) {
    final bool filled = data.isFilled(day);
    return Semantics(
      button: true,
      label: '$fullDate, ${filled ? l10n.alreadyFilled : l10n.noAnswers}',
      onTap: () => onTap(day),
      excludeSemantics: true,
      child: InkWell(
        onTap: () => onTap(day),
        borderRadius: BorderRadius.circular(12),
        child: Column(
          spacing: 6,
          children: [
            Text(
              name,
              maxLines: 1,
              textScaler: TextScaler.noScaling,
              style: _nameStyle.copyWith(
                fontSize: nameSize,
                color: isToday ? AppleStyle.accent : null,
                fontWeight: isToday ? FontWeight.w700 : null,
              ),
            ),
            _Mark(
              dayOfMonth: day.day,
              isToday: isToday,
              filled: filled,
              weekly: data.weekly.contains(day),
            ),
          ],
        ),
      ),
    );
  }
}

/// A day's circle: a check or "LARS" on green once it is filled in, else its
/// number, in a violet ring if it is today.
class _Mark extends StatelessWidget {
  const _Mark({
    required this.dayOfMonth,
    required this.isToday,
    required this.filled,
    required this.weekly,
  });

  final int dayOfMonth;
  final bool isToday;
  final bool filled;
  final bool weekly;

  static const Duration _change = Duration(milliseconds: 350);

  @override
  Widget build(BuildContext context) {
    final Color fill = filled
        ? AppleStyle.successWash
        : isToday
        ? AppleStyle.card
        : AppleStyle.surface;
    return AnimatedContainer(
      duration: _change,
      width: 34,
      height: 34,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        border: Border.all(
          color: isToday && !filled ? AppleStyle.accent : fill,
          width: 2,
        ),
      ),
      child: AnimatedSwitcher(
        duration: _change,
        child: FittedBox(
          key: ValueKey(filled),
          fit: BoxFit.scaleDown,
          child: filled && !weekly
              ? const Icon(
                  Icons.check_rounded,
                  size: 20,
                  color: AppleStyle.successText,
                )
              : Text(
                  filled ? 'LARS' : '$dayOfMonth',
                  textScaler: TextScaler.noScaling,
                  style: AppleStyle.number.copyWith(
                    fontSize: filled ? 10.5 : 15,
                    height: 1,
                    color: filled
                        ? AppleStyle.successText
                        : isToday
                        ? AppleStyle.accent
                        : AppleStyle.secondaryText,
                  ),
                ),
        ),
      ),
    );
  }
}
