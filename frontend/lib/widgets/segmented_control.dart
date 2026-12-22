import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../theme/apple_style.dart';

/// Segmented control: equal segments on a grey track, a white thumb under
/// the chosen one.
class SegmentedControl extends StatelessWidget {
  const SegmentedControl({
    super.key,
    required this.segments,
    required this.position,
    required this.onSelected,
    this.trackColor = AppleStyle.segmentTrack,
  });

  /// Icon (or null) and label of each segment.
  final List<(IconData?, String)> segments;

  /// Index of the chosen segment; a fraction while the thumb is on its way.
  final double position;
  final ValueChanged<int> onSelected;
  final Color trackColor;

  /// The size at which the longest label fits its segment. All share it.
  double _labelSize(BuildContext context, double segmentWidth) {
    final style = DefaultTextStyle.of(context).style.merge(_Segment.textStyle);
    double widest = 0;
    for (final (icon, label) in segments) {
      final double text = TextPainter.computeWidth(
        text: TextSpan(text: label, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      );
      widest = math.max(widest, text + (icon == null ? 0 : _Segment.iconWidth));
    }
    final double room = segmentWidth - 2 * _Segment.inset;
    return style.fontSize! * math.min(1, room / widest);
  }

  @override
  Widget build(BuildContext context) {
    final int selected = position.round();
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: AppleStyle.cardDecoration(color: trackColor, radius: 14),
      child: Stack(
        children: [
          Positioned.fill(
            child: Align(
              alignment: Alignment(-1 + 2 * position / (segments.length - 1), 0),
              child: FractionallySizedBox(
                widthFactor: 1 / segments.length,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: AppleStyle.cardDecoration(radius: 11).copyWith(
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1F1B1830),
                        blurRadius: 3,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final double labelSize =
                  _labelSize(context, constraints.maxWidth / segments.length);
              return Row(
                children: [
                  for (final (i, (icon, label)) in segments.indexed)
                    Expanded(
                      child: _Segment(
                        icon: icon,
                        label: label,
                        labelSize: labelSize,
                        selected: i == selected,
                        onTap: () => onSelected(i),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.icon,
    required this.label,
    required this.labelSize,
    required this.selected,
    required this.onTap,
  });

  final IconData? icon;
  final String label;
  final double labelSize;
  final bool selected;
  final VoidCallback onTap;

  static final TextStyle textStyle = AppleStyle.label.copyWith(fontSize: 14.5);
  static const double iconWidth = 17 + 6; // the icon and the gap after it
  static const double inset = 4;

  @override
  Widget build(BuildContext context) {
    final Color color =
        selected ? AppleStyle.primaryText : AppleStyle.secondaryText;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 38),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: inset),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    if (icon != null)
                      Icon(
                        icon,
                        size: 17,
                        color: selected ? AppleStyle.accent : color,
                      ),
                    Text(
                      label,
                      maxLines: 1,
                      style: textStyle.copyWith(
                        fontSize: labelSize,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
