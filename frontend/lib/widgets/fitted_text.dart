import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Text that is set smaller where the phone's text size leaves it no room:
/// its longest word always fits on a line or, with [oneLine], all of it does.
class FittedText extends StatelessWidget {
  const FittedText(
    this.text, {
    super.key,
    this.style = const TextStyle(),
    this.oneLine = false,
  });

  final String text;
  final TextStyle style;
  final bool oneLine;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Text(
        text,
        maxLines: oneLine ? 1 : null,
        textScaler: TextScaler.noScaling,
        style: style.copyWith(
          fontSize: fittingFontSize(
            context,
            [text],
            style,
            constraints.maxWidth,
            longestWord: !oneLine,
          ),
        ),
      ),
    );
  }
}

/// Width of the widest of [texts] in [style] at the phone's text size. With
/// [longestWord], of the widest single word, for texts that may wrap.
double textWidth(
  BuildContext context,
  Iterable<String> texts,
  TextStyle style, {
  bool longestWord = false,
}) {
  double widest = 0;
  for (final text in texts) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    widest = math.max(
      widest,
      longestWord ? painter.minIntrinsicWidth : painter.width,
    );
    painter.dispose();
  }
  return widest;
}

/// The font size of [style] at the phone's text size, or the smaller one at
/// which each of [texts] (or its [longestWord]) fits into [room]. The phone's
/// setting is in it already: draw with [TextScaler.noScaling].
double fittingFontSize(
  BuildContext context,
  Iterable<String> texts,
  TextStyle style,
  double room, {
  bool longestWord = false,
}) {
  final double size = MediaQuery.textScalerOf(
    context,
  ).scale(DefaultTextStyle.of(context).style.merge(style).fontSize!);
  final double width =
      textWidth(context, texts, style, longestWord: longestWord);
  // One less than the room, because widths are rounded up. There is no room at
  // all while the app has no window yet.
  return width > room && room > 1 ? size * (room - 1) / width : size;
}
