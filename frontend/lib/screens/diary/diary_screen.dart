import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../services/diary.dart';
import '../../theme/apple_style.dart';
import '../../widgets/content_width.dart';
import '../../widgets/late_spinner.dart';
import '../../widgets/screen_headline.dart';
import 'widgets/day_card.dart';
import 'widgets/diary_chart.dart';
import 'widgets/diary_problem.dart';

/// The patient's own answers: a week to a year at a glance, and any day of it
/// with everything that was answered. No scores are judged and no advice is
/// given here.
class DiaryScreen extends StatefulWidget {
  const DiaryScreen({super.key, required this.diary});

  final Diary diary;

  @override
  State<DiaryScreen> createState() => DiaryScreenState();
}

/// Public state — exposed so `main.dart` can call [show] through a
/// `GlobalKey<DiaryScreenState>`.
class DiaryScreenState extends State<DiaryScreen> {
  // LARS is filled in once a week, so a month is the shortest period that
  // shows more than a dot or two.
  DiaryPeriod _period = DiaryPeriod.month;

  final GlobalKey _dayCard = GlobalKey();

  /// The least height of the day card, see [_keepPageInPlace].
  double _dayHeight = 0;

  /// Before another day comes: if it has fewer answers, the page must not get
  /// so short that it moves. The chart and the arrows stay under the finger.
  void _keepPageInPlace() {
    final card = _dayCard.currentContext!;
    final below = Scrollable.of(card).position.extentAfter;
    _dayHeight = math.max(0, card.size!.height - below);
  }

  void _choose(DateTime day) {
    _keepPageInPlace();
    widget.diary.choose(day);
  }

  /// Opens [day]. Its card is under the chart, so on a small phone the page
  /// has to scroll there.
  void show(DateTime day) {
    _dayHeight = 0;
    widget.diary.choose(day);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final card = _dayCard.currentContext;
      if (card == null) return;
      Scrollable.ensureVisible(
        card,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final diary = widget.diary;
    return Material(
      color: AppleStyle.surface,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: ContentWidth(
            child: ListenableBuilder(
              listenable: diary,
              builder: (context, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  ScreenHeadline(l10n.diary),
                  // Also above a diary that is there: it may be out of date.
                  if (diary.problem != null) DiaryProblem(diary),
                  ...switch (diary.data) {
                    final data?
                        when data.lastFilled == null && data.steps.isEmpty =>
                      [_message(l10n.answersAppearHere)],
                    final data? => _diary(data),
                    null when diary.loggedOut => [
                      _message(l10n.pleaseSetPatientCode),
                    ],
                    null when diary.problem != null => [],
                    null => [
                      const Padding(
                        padding: EdgeInsets.only(top: 160),
                        child: Center(child: LateSpinner()),
                      ),
                    ],
                  },
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _message(String text) => Container(
    decoration: AppleStyle.cardDecoration(),
    padding: const EdgeInsets.all(18),
    child: Text(text, style: AppleStyle.detail),
  );

  List<Widget> _diary(DiaryData data) {
    final diary = widget.diary;
    final lastDay = data.lastDay;
    final firstDay = lastDay.subtract(Duration(days: _period.days - 1));
    bool isInPeriod(DateTime day) =>
        !day.isBefore(firstDay) && !day.isAfter(lastDay);
    // The last filled day of the period, unless the patient chose one in it.
    final day = [
      ?diary.chosenDay,
      ?data.lastFilled,
      lastDay,
    ].firstWhere(isInPeriod);
    return [
      if (data.daily.isNotEmpty ||
          data.lars.isNotEmpty ||
          data.steps.isNotEmpty)
        Container(
          decoration: AppleStyle.cardDecoration(),
          padding: const EdgeInsets.all(18),
          child: DiaryChart(
            data: data,
            period: _period,
            chosenDay: day,
            onPeriod: (period) => setState(() {
              _keepPageInPlace();
              _period = period;
            }),
            onDay: _choose,
          ),
        ),
      DayCard(
        key: _dayCard,
        data: data,
        day: day,
        minHeight: _dayHeight,
        onPrevious: day.isAfter(firstDay)
            ? () => _choose(day.subtract(const Duration(days: 1)))
            : null,
        onNext: day.isBefore(lastDay)
            ? () => _choose(day.add(const Duration(days: 1)))
            : null,
      ),
    ];
  }
}
