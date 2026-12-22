import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../l10n/app_localizations.dart';
import '../theme/apple_style.dart';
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
  bool _isLoadingInProgress = false;

  /// The day the patient touched on the chart; null shows the latest values.
  DateTime? _touchedDay;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> refresh() async {
    _isLoadingInProgress = false;
    await _loadData();
  }

  Future<void> _loadData() async {
    if (_isLoadingInProgress) return;
    
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _isLoadingInProgress = true;
    });

    try {
      final api = ApiService();
      final patientCode = await api.getPatientCode();
      
      if (patientCode == null || patientCode.isEmpty) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _larsData = [];
          _stepsData = [];
          _errorMessage = 'No patient code set';
          _isLoadingInProgress = false;
        });
        return;
      }

      // Backend accepts: weekly | monthly | 3months | 6months | yearly.
      final periodStr = switch (_selectedPeriod) {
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

      if (!mounted) return;

      setState(() {
        _larsData = larsSpots;
        _stepsData = stepsSpots;
        _touchedDay = null;
        _isLoading = false;
        _errorMessage = null;
        _isLoadingInProgress = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Failed to fetch LARS data:${e.toString()}';
          _larsData = [];
          _stepsData = [];
          _isLoadingInProgress = false;
        });
      }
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

  /// Days to name under the chart, newest first.
  List<(DateTime, String)> _ticks(DateTime today, String locale) {
    // Always counted from the local calendar day.
    final days = [
      for (var i = 0; i <= _windowDays; i++)
        DateTime(today.year, today.month, today.day - i),
    ];
    final (List<DateTime> marked, DateFormat format) = switch (_selectedPeriod) {
      TimePeriod.weekly => (days, DateFormat.E(locale)),
      // Not today itself: its name would not fit under the last bar.
      TimePeriod.monthly => (
          [for (var i = 2; i < days.length; i += 7) days[i]],
          DateFormat.MMMd(locale),
        ),
      _ => (
          [for (final day in days) if (day.day == 1) day],
          DateFormat('LLL', locale),
        ),
    };
    return [for (final day in marked) (day, format.format(day))];
  }

  /// The entry written out above the chart: the one closest to the day the
  /// patient touched, or the latest.
  DayValue? _shown(List<DayValue> entries) {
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
            trackColor: AppleStyle.inputFill,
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
        // While another period loads, the old one stays, faded.
        AnimatedOpacity(
          opacity: _isLoading ? 0.4 : 1,
          duration: const Duration(milliseconds: 150),
          child: _content(l10n),
        ),
      ],
    );
  }

  Widget _content(AppLocalizations l10n) {
    if (_larsData.isEmpty && _stepsData.isEmpty) {
      return SizedBox(
        height: 220,
        child: Center(
          child: _isLoading
              ? const CircularProgressIndicator()
              : Text(
                  switch (_errorMessage) {
                    null => l10n.completeWeeklyQuestionnairesToSeeStatistics,
                    'No patient code set' => l10n.noPatientCodeSet,
                    final message
                        when message.startsWith('Failed to fetch LARS data:') =>
                      l10n.failedToFetchLarsData(message
                          .substring('Failed to fetch LARS data:'.length)
                          .trim()),
                    final message => message,
                  },
                  style: AppleStyle.note.copyWith(fontSize: 15),
                  textAlign: TextAlign.center,
                ),
        ),
      );
    }

    final String locale = Localizations.localeOf(context).toString();
    final DayValue? lars = _shown(_larsData);
    final DayValue? steps = _shown(_stepsData);
    final formatSteps = NumberFormat.decimalPattern(locale);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        if (lars == null)
          Text(
            l10n.completeWeeklyQuestionnairesToSeeStatistics,
            style: AppleStyle.note,
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            if (lars != null)
              Expanded(
                child: _Readout(
                  color: AppleStyle.accent,
                  name: 'LARS',
                  day: DateFormat.MMMd(locale).format(lars.day),
                  value: '${lars.value}',
                ),
              ),
            if (steps != null)
              Expanded(
                child: _Readout(
                  color: AppleStyle.steps,
                  name: l10n.steps,
                  day: DateFormat.MMMd(locale).format(steps.day),
                  value: formatSteps.format(steps.value),
                ),
              ),
          ],
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final today = DateTime.now();
            final double width = constraints.maxWidth;
            final chart = LarsChartPainter(
              lars: _larsData,
              steps: _stepsData,
              shownLars: lars,
              shownSteps: steps,
              lastDay: today,
              dayCount: _windowDays + 1,
              ticks: _ticks(today, locale),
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

/// A value of one series in large type, under the series' color, its name and
/// the day.
class _Readout extends StatelessWidget {
  const _Readout({
    required this.color,
    required this.name,
    required this.day,
    required this.value,
  });

  final Color color;
  final String name;
  final String day;
  final String value;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              spacing: 7,
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration:
                      BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                Text('$name · $day', style: AppleStyle.note),
              ],
            ),
          ),
          Text(value, style: AppleStyle.number.copyWith(fontSize: 30)),
        ],
      ),
    );
  }
}
