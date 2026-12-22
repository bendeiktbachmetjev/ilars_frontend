import 'package:flutter/material.dart';
import '../services/api_error.dart';
import '../services/api_service.dart';
import '../l10n/app_localizations.dart';
import '../theme/apple_style.dart';
import 'fitted_text.dart';
import 'lars_chart_painter.dart';
import 'segmented_control.dart';
import 'package:intl/intl.dart';

enum TimePeriod { weekly, monthly, threeMonths, sixMonths, yearly }

class LarsLineChart extends StatefulWidget {
  const LarsLineChart({super.key});

  @override
  State<LarsLineChart> createState() => LarsLineChartState();
}

class LarsLineChartState extends State<LarsLineChart> {
  // LARS is filled once a week, so a month is the shortest period that shows
  // more than a dot or two.
  TimePeriod _selectedPeriod = TimePeriod.monthly;
  List<DayValue> _larsData = [];
  List<DayValue> _stepsData = [];
  bool _isLoading = true;
  String? _errorMessage;

  /// The day the patient touched on the chart; null shows the latest values.
  DateTime? _touchedDay;

  // Each load gets a number; only the newest one may change the chart.
  int _loadNumber = 0;

  // Whose data is on screen and for which period; null when there is none.
  (String, TimePeriod)? _shown;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> refresh() => _loadData();

  /// Data of the same patient and period stays on screen during a refresh, and
  /// also if the refresh fails.
  Future<void> _loadData() async {
    final number = ++_loadNumber;
    final period = _selectedPeriod;
    setState(() {
      _isLoading = _shown?.$2 != period;
      _errorMessage = null;
    });

    var keepData = false;
    try {
      final api = ApiService();
      final patientCode = await api.getPatientCode();
      
      if (!mounted || number != _loadNumber) return;

      if (patientCode == null || patientCode.isEmpty) {
        setState(() {
          _isLoading = false;
          _larsData = [];
          _stepsData = [];
          _errorMessage = 'No patient code set';
          _shown = null;
        });
        return;
      }

      keepData = _shown == (patientCode, period);
      if (!keepData) {
        setState(() {
          _isLoading = true;
          if (_shown?.$1 != patientCode) {
            // Of another patient: not even faded.
            _larsData = [];
            _stepsData = [];
          }
        });
      }

      // Backend accepts: weekly | monthly | 3months | 6months | yearly.
      final periodStr = switch (period) {
        TimePeriod.weekly => 'weekly',
        TimePeriod.monthly => 'monthly',
        TimePeriod.threeMonths => '3months',
        TimePeriod.sixMonths => '6months',
        TimePeriod.yearly => 'yearly',
      };
      
      final futures = await Future.wait([
        api.getLarsData(patientCode: patientCode, period: periodStr),
        api.getStepsChartData(patientCode: patientCode, period: periodStr).catchError((_) => {'status': 'ok', 'data': []})
      ]);

      final larsResp = futures[0];
      final stepsResp = futures[1];

      final List<DayValue> larsSpots = [];
      final List<DayValue> stepsSpots = [];

      if (larsResp['status'] == 'ok' && larsResp['data'] != null) {
        for (var item in larsResp['data']) {
          if (item['score'] != null && item['date'] != null) {
            larsSpots.add((
              day: DateTime.parse(item['date']),
              value: item['score'] as num,
            ));
          }
        }
        larsSpots.sort((a, b) => a.day.compareTo(b.day));
      }

      // Use raw daily step counts — no moving average, no aggregation.
      // User preference: show concrete entries in every scale.
      if (stepsResp['status'] == 'ok' && stepsResp['data'] != null) {
        for (var item in stepsResp['data']) {
          if (item['steps'] != null && item['date'] != null) {
            stepsSpots.add((
              day: DateTime.parse(item['date']),
              value: item['steps'] as num,
            ));
          }
        }
        stepsSpots.sort((a, b) => a.day.compareTo(b.day));
      }

      if (!mounted || number != _loadNumber) return;

      setState(() {
        _larsData = larsSpots;
        _stepsData = stepsSpots;
        _touchedDay = null;
        _isLoading = false;
        _errorMessage = null;
        _shown = (patientCode, period);
      });
    } catch (e) {
      if (!mounted || number != _loadNumber || keepData) return;
      setState(() {
        _isLoading = false;
        _errorMessage = apiErrorText(AppLocalizations.of(context)!, e);
        _larsData = [];
        _stepsData = [];
        _shown = null;
      });
    }
  }

  int get _windowDays {
    switch (_selectedPeriod) {
      case TimePeriod.weekly:
        return 7;
      case TimePeriod.monthly:
        return 30;
      case TimePeriod.threeMonths:
        return 90;
      case TimePeriod.sixMonths:
        return 180;
      case TimePeriod.yearly:
        return 365;
    }
  }

  /// "Dec 14" in the phone's language. The short Lithuanian form, "12-14",
  /// would look like a range of values here.
  DateFormat _dayFormat(String locale) =>
      locale == 'lt' ? DateFormat('MMM d', locale) : DateFormat.MMMd(locale);

  /// Days to name under the chart, newest first.
  List<(DateTime, String)> _ticks(DateTime lastDay, String locale) {
    // Always counted in local calendar days.
    final days = [
      for (var i = 0; i <= _windowDays; i++)
        DateTime(lastDay.year, lastDay.month, lastDay.day - i),
    ];
    final (List<DateTime> marked, DateFormat format) = switch (_selectedPeriod) {
      TimePeriod.weekly => (days, DateFormat.E(locale)),
      // Not the last day: its name would not fit under the last bar.
      TimePeriod.monthly => (
          [for (var i = 2; i < days.length; i += 7) days[i]],
          _dayFormat(locale),
        ),
      // The name of a month stands under its middle.
      _ => (
          [for (final day in days) if (day.day == 15) day],
          DateFormat('LLL', locale),
        ),
    };
    return [for (final day in marked) (day, format.format(day))];
  }

  /// The entry written out above the chart: the one closest to the day the
  /// patient touched, or the latest.
  DayValue? _entryToRead(List<DayValue> entries) {
    if (entries.isEmpty) return null;
    final touched = _touchedDay;
    if (touched == null) return entries.last;
    Duration distance(DayValue e) => e.day.difference(touched).abs();
    return entries.reduce((a, b) => distance(b) < distance(a) ? b : a);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(end: _selectedPeriod.index.toDouble()),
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
            onSelected: (index) {
              setState(() => _selectedPeriod = TimePeriod.values[index]);
              _loadData();
            },
          ),
        ),
        const SizedBox(height: 18),
        Stack(
          alignment: Alignment.center,
          children: [
            // While another period loads, the old one stays, faded.
            AnimatedOpacity(
              opacity: _isLoading ? 0.4 : 1,
              duration: const Duration(milliseconds: 150),
              child: _content(l10n),
            ),
            if (_isLoading) const _LateSpinner(),
          ],
        ),
      ],
    );
  }

  Widget _content(AppLocalizations l10n) {
    if (_larsData.isEmpty && _stepsData.isEmpty) {
      return SizedBox(
        height: 220,
        child: _isLoading
            ? null
            : Center(
                child: Text(
                  switch (_errorMessage) {
                    null => l10n.completeWeeklyQuestionnairesToSeeStatistics,
                    'No patient code set' => l10n.noPatientCodeSet,
                    final message => message,
                  },
                  style: AppleStyle.note.copyWith(fontSize: 15),
                  textAlign: TextAlign.center,
                ),
              ),
      );
    }

    final String locale = Localizations.localeOf(context).toString();
    final DayValue? lars = _entryToRead(_larsData);
    final DayValue? steps = _entryToRead(_stepsData);
    final formatDay = _dayFormat(locale);
    final formatSteps = NumberFormat.decimalPattern(locale);
    // West of Greenwich the server dates an evening's score as the next day.
    DateTime lastDay = DateTime.now();
    if (_larsData.isNotEmpty && _larsData.last.day.isAfter(lastDay)) {
      lastDay = _larsData.last.day;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        _Readouts([
          if (lars == null)
            (AppleStyle.accent, 'LARS', null)
          else
            (
              AppleStyle.accent,
              'LARS · ${formatDay.format(lars.day)}',
              '${lars.value}',
            ),
          if (steps != null)
            (
              AppleStyle.stepsShown,
              '${l10n.steps} · ${formatDay.format(steps.day)}',
              formatSteps.format(steps.value),
            ),
        ]),
        LayoutBuilder(
          builder: (context, constraints) {
            final double width = constraints.maxWidth;
            final chart = LarsChartPainter(
              lars: _larsData,
              steps: _stepsData,
              shownLars: lars,
              shownSteps: steps,
              lastDay: lastDay,
              dayCount: _windowDays + 1,
              ticks: _ticks(lastDay, locale),
              formatSteps: formatSteps.format,
              labelStyle: DefaultTextStyle.of(context)
                  .style
                  .merge(AppleStyle.note)
                  .copyWith(fontSize: 12, height: 1.2),
              textScaler: MediaQuery.textScalerOf(context),
            );
            void touch(Offset position) => setState(
                  () => _touchedDay = chart.dayAt(position.dx, width),
                );
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              // The values are read out above.
              excludeFromSemantics: true,
              onTapUp: (details) => touch(details.localPosition),
              onHorizontalDragUpdate: (details) => touch(details.localPosition),
              child: CustomPaint(
                size: Size(width, chart.height),
                painter: chart,
              ),
            );
          },
        ),
      ],
    );
  }
}

/// A spinner that comes into view only if the loading takes a while, so that a
/// quick one does not flicker.
class _LateSpinner extends StatelessWidget {
  const _LateSpinner();

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: const Interval(0.6, 1),
      builder: (context, opacity, spinner) =>
          Opacity(opacity: opacity, child: spinner),
      child: const CircularProgressIndicator(),
    );
  }
}

/// The measured values, side by side: what and when, and the number large. All
/// of them are set in the size at which the longest one fits.
class _Readouts extends StatelessWidget {
  const _Readouts(this.values);

  /// Color, caption and number ("—" while there is none) of each.
  final List<(Color, String, String?)> values;

  static const double _gap = 12; // between two values
  static const double _dot = 9;
  static const double _dotGap = 7;
  static final TextStyle _numberStyle = AppleStyle.number.copyWith(fontSize: 30);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width =
            (constraints.maxWidth + _gap) / values.length - _gap;
        final double captionSize = fittingFontSize(
          context,
          [for (final (_, caption, _) in values) caption],
          AppleStyle.note,
          width - _dot - _dotGap,
        );
        final double numberSize = fittingFontSize(
          context,
          [for (final (_, _, number) in values) number ?? '—'],
          _numberStyle,
          width,
        );
        return Row(
          spacing: _gap,
          children: [
            for (final (color, caption, number) in values)
              Expanded(
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        spacing: _dotGap,
                        children: [
                          Container(
                            width: _dot,
                            height: _dot,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          Text(
                            caption,
                            textScaler: TextScaler.noScaling,
                            style: AppleStyle.note
                                .copyWith(fontSize: captionSize),
                          ),
                        ],
                      ),
                      Text(
                        number ?? '—',
                        textScaler: TextScaler.noScaling,
                        style: _numberStyle.copyWith(
                          fontSize: numberSize,
                          color:
                              number == null ? AppleStyle.secondaryText : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
