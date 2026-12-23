import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../services/diary.dart';
import '../../../theme/apple_style.dart';

/// The names of the chart's rows in the language of the app.
typedef DiaryRowNames = ({
  String stool,
  String night,
  String urgent,
  String leakage,
  String lars,
  String steps,
});

/// One line of the chart: its name, the space above it, how high its drawing
/// is, and what draws it, given its top edge.
typedef _Row = ({
  String name,
  double gap,
  double height,
  void Function(Canvas canvas, double top) draw,
});

/// The diary at a glance: rows for the answers, the LARS total and the steps,
/// each with its own scale, over one row of days. Every day is drawn as it was
/// answered, whatever the period: no averages. A day without answers stays
/// empty, and the light band marks the [chosenDay].
class DiaryChartPainter extends CustomPainter {
  DiaryChartPainter({
    required this.data,
    required this.lastDay,
    required this.dayCount,
    required this.chosenDay,
    required this.names,
    required this.ticks,
    required this.labelStyle,
    required this.textScaler,
    required this.width,
  });

  final DiaryData data;
  final DateTime lastDay;
  final int dayCount;
  final DateTime chosenDay;
  final DiaryRowNames names;

  /// Days to name under the chart, newest first.
  final List<(DateTime, String)> ticks;
  final TextStyle labelStyle;
  final TextScaler textScaler;
  final double width;

  static const double _larsMax = 42; // the highest possible LARS score
  static const double _larsPlot = 36;
  static const double _bars = 38; // height of the longest bar
  static const double _dot = 3.5;
  static const double _chosenDot = 5.5;
  static const double _dotRing = 2; // around it, in the color behind it
  static const double _mark = 7; // height of a "yes"
  static const double _speck = 2; // height of a "no" or a zero

  // ---- Rows ---------------------------------------------------------------
  /// What the patient has never had an answer to is left out.
  late final List<_Row> _rows = [
    if (data.daily.isNotEmpty) ...[
      (name: names.stool, gap: 0, height: _bars, draw: _paintStool),
      _yesNoRow(names.night, 'night_stools', gap: 12),
      _yesNoRow(names.urgent, 'urgency'),
      _yesNoRow(names.leakage, 'leakage'),
    ],
    if (data.lars.isNotEmpty)
      (
        name: names.lars,
        gap: 16,
        height: _numberRoom + _larsPlot + _dot,
        draw: _paintLars,
      ),
    if (data.steps.isNotEmpty)
      (name: names.steps, gap: 8, height: _bars, draw: _paintSteps),
  ];

  _Row _yesNoRow(String name, String column, {double gap = 7}) => (
    name: name,
    gap: gap,
    height: _mark,
    draw: (canvas, top) => _paintYesNo(canvas, top, column),
  );

  // ---- Labels -------------------------------------------------------------
  TextPainter _label(String text, [TextStyle? style]) => TextPainter(
    text: TextSpan(text: text, style: labelStyle.merge(style)),
    textDirection: TextDirection.ltr,
    textScaler: textScaler,
  )..layout();

  late final List<TextPainter> _names = [
    for (final row in _rows)
      _label(
        row.name,
        const TextStyle(fontSize: 14, color: AppleStyle.primaryText),
      ),
  ];

  static const _numberStyle = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppleStyle.primaryText,
  );

  /// Above the LARS line, for the number at its end.
  late final double _numberRoom = _label('0', _numberStyle).height + 5;

  late final double _nameHeight = _names.first.height;

  /// Room for the names beside their rows, or null where they take too much of
  /// it: then each stands above its row.
  late final double? _besideNames = () {
    final double room = 14 + _names.map((name) => name.width).reduce(math.max);
    return room > width * 0.42 ? null : room;
  }();

  late final double _left = _besideNames ?? 0;

  // ---- Heights ------------------------------------------------------------
  /// The top and the bottom of each row, with its name.
  late final List<(double, double)> _places = () {
    final places = <(double, double)>[];
    double y = 0;
    for (final row in _rows) {
      final double top = places.isEmpty ? 0 : y + row.gap;
      y = _besideNames == null
          ? top + _nameHeight + 4 + row.height
          : top + math.max(_nameHeight, row.height);
      places.add((top, y));
    }
    return places;
  }();

  late final double _bottom = _places.last.$2;

  late final double height = _bottom + 10 + _label('0').height;

  // ---- Days ---------------------------------------------------------------
  late final double _slot = (width - _left) / dayCount;

  bool _isShown(DateTime day) {
    final int ago = lastDay.difference(day).inDays;
    return ago >= 0 && ago < dayCount;
  }

  /// Middle of the slot of [day].
  double xOf(DateTime day) =>
      width - (lastDay.difference(day).inDays + 0.5) * _slot;

  /// The day under a finger at [x]. Where the days are too thin to aim at, it
  /// is the closest one that is filled in.
  DateTime dayAt(double x) {
    DateTime day(int ago) => lastDay.subtract(Duration(days: ago));
    final int touched = ((width - x) / _slot).floor().clamp(0, dayCount - 1);
    for (var off = 0; off <= 6 ~/ _slot; off++) {
      for (final near in [day(touched - off), day(touched + off)]) {
        if (_isShown(near) && data.isFilled(near)) return near;
      }
    }
    return day(touched);
  }

  /// The day names that fit side by side, each with its left edge: all of
  /// them, or every second, third and so on.
  List<(double, TextPainter)> placeTicks() {
    final labels = [for (final (day, name) in ticks) (xOf(day), _label(name))];
    for (var every = 1; ; every++) {
      final placed = [
        for (var i = 0; i < labels.length; i += every)
          (
            clampDouble(
              labels[i].$1 - labels[i].$2.width / 2,
              0,
              math.max(0, width - labels[i].$2.width),
            ),
            labels[i].$2,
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
    final double band = math.max(_slot, 12);
    canvas.drawRRect(
      RRect.fromLTRBR(
        xOf(chosenDay) - band / 2,
        -4,
        xOf(chosenDay) + band / 2,
        _bottom + 4,
        const Radius.circular(6),
      ),
      Paint()..color = AppleStyle.accentWash,
    );
    for (final (i, row) in _rows.indexed) {
      final (top, bottom) = _places[i];
      if (_besideNames == null) {
        _names[i].paint(canvas, Offset(0, top));
        row.draw(canvas, bottom - row.height);
      } else {
        final double middle = (top + bottom) / 2;
        _names[i].paint(canvas, Offset(0, middle - _nameHeight / 2));
        row.draw(canvas, middle - row.height / 2);
      }
    }
    for (final (left, name) in placeTicks()) {
      name.paint(canvas, Offset(left, _bottom + 10));
    }
  }

  void _paintStool(Canvas canvas, double top) => _paintBars(
    canvas,
    top + _bars,
    {
      for (final MapEntry(key: day, value: answers) in data.daily.entries)
        if (answers['stool_count'] case final num count) day: count,
    },
    fullHeight: 5,
    color: AppleStyle.accentSoft,
    chosenColor: AppleStyle.accent,
  );

  void _paintSteps(Canvas canvas, double top) => _paintBars(
    canvas,
    top + _bars,
    data.steps,
    fullHeight: 1000,
    color: AppleStyle.steps,
    chosenColor: AppleStyle.stepsShown,
  );

  /// A bar for each value. The highest one of the period, or [fullHeight] if
  /// all are lower, is [_bars] high.
  void _paintBars(
    Canvas canvas,
    double bottom,
    Map<DateTime, num> values, {
    required num fullHeight,
    required Color color,
    required Color chosenColor,
  }) {
    final shown = [
      for (final MapEntry(key: day, :value) in values.entries)
        if (_isShown(day)) (day, value),
    ];
    final num highest = shown.fold(
      fullHeight,
      (highest, e) => math.max(highest, e.$2),
    );
    // Over half a year the bars get too thin for gaps between them.
    final double thickness = _slot < 2 ? _slot : math.min(_slot * 0.64, 18);
    RRect bar(DateTime day, num value, double thickness) {
      final corner = Radius.circular(math.min(thickness / 3, 4));
      return RRect.fromLTRBAndCorners(
        xOf(day) - thickness / 2,
        // Zero is an answer too.
        bottom - math.max(_speck, value / highest * _bars),
        xOf(day) + thickness / 2,
        bottom,
        topLeft: corner,
        topRight: corner,
      );
    }

    // One path: bars that touch leave no seams between them.
    final bars = Path();
    for (final (day, value) in shown) {
      if (day != chosenDay) bars.addRRect(bar(day, value, thickness));
    }
    canvas.drawPath(bars, Paint()..color = color);
    if (values[chosenDay] case final value?) {
      canvas.drawRRect(
        bar(chosenDay, value, math.max(thickness, 2.5)),
        Paint()..color = chosenColor,
      );
    }
  }

  /// A mark for each day that was not "No" or "None", a speck for one that was.
  void _paintYesNo(Canvas canvas, double top, String column) {
    final double middle = top + _mark / 2;
    void add(Path path, DateTime day, double width, double height) {
      path.addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(xOf(day), middle),
            width: width,
            height: height,
          ),
          Radius.circular(width / 2),
        ),
      );
    }

    final double room = _slot < 2 ? _slot : _slot * 0.86;
    final yes = Path();
    final no = Path();
    for (final MapEntry(key: day, value: answers) in data.daily.entries) {
      final answer = answers[column];
      if (answer == null || !_isShown(day)) continue;
      if (answer == 'No' || answer == 'None') {
        add(no, day, math.min(room, _speck), _speck);
      } else if (day != chosenDay) {
        add(yes, day, math.min(room, _mark), _mark);
      } else {
        final chosen = Path();
        add(chosen, day, clampDouble(room, 2.5, _mark), _mark);
        canvas.drawPath(chosen, Paint()..color = AppleStyle.accent);
      }
    }
    canvas.drawPath(no, Paint()..color = AppleStyle.outline);
    canvas.drawPath(yes, Paint()..color = AppleStyle.accentSoft);
  }

  /// The totals as a line, with the first and the last of them written out.
  void _paintLars(Canvas canvas, double top) {
    Offset at(DateTime day, num score) => Offset(
      xOf(day),
      top + _numberRoom + (1 - score / _larsMax) * _larsPlot,
    );
    final shown = [
      for (final MapEntry(key: day, value: score) in data.lars.entries)
        if (_isShown(day)) (at(day, score), score),
    ];
    if (shown.isEmpty) return;
    final points = [for (final (point, _) in shown) point];
    canvas.drawPath(
      Path()..addPolygon(points, false),
      Paint()
        ..color = AppleStyle.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    void dot(Offset center, double radius, [Color color = AppleStyle.accent]) {
      canvas.drawCircle(center, radius, Paint()..color = color);
    }

    // Dots closer than this would run into one another.
    if (points.last.dx - points.first.dx >= 13 * (points.length - 1)) {
      for (final point in points) {
        dot(point, _dot);
      }
    }
    if (data.lars[chosenDay] case final score? when _isShown(chosenDay)) {
      dot(at(chosenDay, score), _chosenDot + _dotRing, AppleStyle.accentWash);
      dot(at(chosenDay, score), _chosenDot);
    }

    Rect number((Offset, num) entry) {
      final label = _label('${entry.$2}', _numberStyle);
      final double left = clampDouble(
        entry.$1.dx - label.width / 2,
        _left,
        width - label.width,
      );
      // Above the line, also where it rises right beside the dot.
      final double under = points
          .where((p) => (p.dx - entry.$1.dx).abs() < label.width)
          .fold(entry.$1.dy, (highest, p) => math.min(highest, p.dy));
      return Rect.fromLTWH(
        left,
        under - 5 - label.height,
        label.width,
        label.height,
      );
    }

    void write((Offset, num) entry) => _label(
      '${entry.$2}',
      _numberStyle,
    ).paint(canvas, number(entry).topLeft);
    write(shown.last);
    if (!number(shown.first).inflate(4).overlaps(number(shown.last))) {
      write(shown.first);
    }
  }

  @override
  bool shouldRepaint(DiaryChartPainter oldDelegate) => true;
}
