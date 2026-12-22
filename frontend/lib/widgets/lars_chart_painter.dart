import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/apple_style.dart';

/// One value on one calendar day.
typedef DayValue = ({DateTime day, num value});

/// The LARS score as a line and, below it, the steps of each day as bars.
///
/// Two panels, each with its own scale, over one row of days. A series
/// without values leaves its panel out.
class LarsChartPainter extends CustomPainter {
  LarsChartPainter({
    required this.lars,
    required this.steps,
    required this.shownLars,
    required this.shownSteps,
    required this.lastDay,
    required this.dayCount,
    required this.ticks,
    required this.formatSteps,
    required this.labelStyle,
    required this.textScaler,
  });

  /// Both oldest first.
  final List<DayValue> lars;
  final List<DayValue> steps;

  /// The values written out above the chart; their marks stand out.
  final DayValue? shownLars;
  final DayValue? shownSteps;

  final DateTime lastDay;
  final int dayCount;

  /// Days to name under the chart, newest first.
  final List<(DateTime, String)> ticks;
  final String Function(num steps) formatSteps;
  final TextStyle labelStyle;
  final TextScaler textScaler;

  static const double _larsMax = 42; // the highest possible LARS score
  static const double _stepsPlot = 56;
  static const double _shownDot = 6.5;
  static const double _dotRing = 2; // in the card's color, around each dot

  double get _larsPlot => steps.isEmpty ? 150 : 118;

  // ---- Scales -------------------------------------------------------------
  /// Top of the steps scale: a round number just above the highest day.
  late final double _stepsMax = () {
    final highest = steps.fold<num>(1000, (max, s) => math.max(max, s.value));
    final unit = math.pow(10, (math.log(highest) / math.ln10).floor());
    return [1, 1.5, 2, 3, 4, 5, 6, 8, 10]
        .map((n) => n * unit.toDouble())
        .firstWhere((n) => n >= highest);
  }();

  // ---- Labels -------------------------------------------------------------
  TextPainter _label(String text) => TextPainter(
        text: TextSpan(text: text, style: labelStyle),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
      )..layout();

  late final List<(int, TextPainter)> _larsLabels = [
    if (lars.isNotEmpty)
      for (final score in const [0, 20, 40]) (score, _label('$score')),
  ];
  late final TextPainter? _stepsLabel =
      steps.isEmpty ? null : _label(formatSteps(_stepsMax));

  /// Room for the scale labels on the left, and a gap after them.
  late final double _gutter = 12 +
      [for (final (_, text) in _larsLabels) text.width, _stepsLabel?.width ?? 0]
          .reduce(math.max);

  late final double _labelHeight = _label('0').height;

  double get _top => math.max(_labelHeight / 2, _shownDot + _dotRing);
  double get _stepsTop => lars.isEmpty
      ? _top
      : _top + _larsPlot + math.max(22, _labelHeight + 6);
  double get _bottom =>
      steps.isEmpty ? _top + _larsPlot : _stepsTop + _stepsPlot;

  double get height => _bottom + 8 + _labelHeight;

  // ---- Days ---------------------------------------------------------------
  double _slot(double width) => (width - _gutter) / dayCount;

  /// Middle of the slot of [day]. Days are counted in UTC, where each has 24
  /// hours; a local day does not when the clocks change.
  double _x(DateTime day, double width) {
    final int daysAgo = DateTime.utc(lastDay.year, lastDay.month, lastDay.day)
        .difference(DateTime.utc(day.year, day.month, day.day))
        .inDays;
    return width - (daysAgo + 0.5) * _slot(width);
  }

  /// The day drawn at [x].
  DateTime dayAt(double x, double width) {
    final int daysAgo =
        ((width - x) / _slot(width)).floor().clamp(0, dayCount - 1);
    return DateTime(lastDay.year, lastDay.month, lastDay.day - daysAgo);
  }

  /// The day names that fit side by side, each with its left edge: all of
  /// them, or every second, third and so on.
  List<(double, TextPainter)> placeTicks(double width) {
    final names = [
      for (final (day, name) in ticks) (_x(day, width), _label(name)),
    ];
    for (var every = 1;; every++) {
      final placed = [
        for (var i = 0; i < names.length; i += every)
          (
            clampDouble(
              names[i].$1 - names[i].$2.width / 2,
              0,
              math.max(0, width - names[i].$2.width),
            ),
            names[i].$2,
          ),
      ];
      final fits = [
        for (var i = 1; i < placed.length; i++)
          placed[i].$1 + placed[i].$2.width + 8 <= placed[i - 1].$1,
      ].every((ok) => ok);
      if (fits) return placed;
    }
  }

  // ---- Drawing ------------------------------------------------------------
  @override
  void paint(Canvas canvas, Size size) {
    final double width = size.width;
    for (final (score, label) in _larsLabels) {
      _gridLine(canvas, width, _larsY(score), label);
    }
    if (steps.isNotEmpty) {
      _gridLine(canvas, width, _stepsTop, _stepsLabel);
      _gridLine(canvas, width, _bottom);
    }
    for (final (left, name) in placeTicks(width)) {
      name.paint(canvas, Offset(left, _bottom + 8));
    }

    // While a shorter period loads, the values are still those of the longer.
    // A dot on the first or the last day may stick out by half.
    const double dot = _shownDot + _dotRing;
    canvas.clipRect(
      Rect.fromLTRB(_gutter - dot, 0, width + dot, size.height),
    );
    if (steps.isNotEmpty) _paintSteps(canvas, width);
    if (lars.isNotEmpty) _paintLars(canvas, width);
  }

  double _larsY(num score) => _top + (1 - score / _larsMax) * _larsPlot;

  void _gridLine(Canvas canvas, double width, double y, [TextPainter? label]) {
    canvas.drawLine(
      Offset(_gutter, y),
      Offset(width, y),
      Paint()..color = AppleStyle.track,
    );
    label?.paint(canvas, Offset(0, y - label.height / 2));
  }

  void _paintLars(Canvas canvas, double width) {
    Offset at(DayValue e) => Offset(_x(e.day, width), _larsY(e.value));
    final points = [for (final e in lars) at(e)];
    canvas.drawPath(
      Path()..addPolygon(points, false),
      Paint()
        ..color = AppleStyle.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    void dot(Offset center, double radius) {
      canvas.drawCircle(
        center,
        radius + _dotRing,
        Paint()..color = AppleStyle.card,
      );
      canvas.drawCircle(center, radius, Paint()..color = AppleStyle.accent);
    }

    // Dots closer than this would run into one another.
    if (points.last.dx - points.first.dx >= 13 * (points.length - 1)) {
      for (final point in points) {
        dot(point, 4);
      }
    }
    if (shownLars case final shown?) dot(at(shown), _shownDot);
  }

  void _paintSteps(Canvas canvas, double width) {
    final double slot = _slot(width);
    // Over half a year the bars get too thin for gaps between them.
    final double thickness = slot < 2 ? slot : math.min(slot * 0.64, 18);
    RRect bar(DayValue e, double thickness) {
      final double left = _x(e.day, width) - thickness / 2;
      final double height = e.value / _stepsMax * _stepsPlot;
      final corner = Radius.circular(math.min(thickness / 3, 4));
      return RRect.fromRectAndCorners(
        Rect.fromLTWH(left, _bottom - height, thickness, height),
        topLeft: corner,
        topRight: corner,
      );
    }

    // One path: bars that touch leave no seams between them.
    final bars = Path();
    for (final e in steps) {
      bars.addRRect(bar(e, thickness));
    }
    canvas.drawPath(bars, Paint()..color = AppleStyle.steps);
    if (shownSteps case final shown?) {
      canvas.drawRRect(
        bar(shown, math.max(thickness, 2.5)),
        Paint()..color = AppleStyle.stepsShown,
      );
    }
  }

  @override
  bool shouldRepaint(LarsChartPainter oldDelegate) => true;
}
