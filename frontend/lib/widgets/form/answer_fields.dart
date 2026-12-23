import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/apple_style.dart';
import '../fitted_text.dart';

const _fade = Duration(milliseconds: 160);

void _choose(VoidCallback change) {
  HapticFeedback.selectionClick();
  change();
}

/// One answer out of several, tappable as a whole.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: GestureDetector(onTap: () => _choose(onTap), child: child),
    );
  }
}

/// A few short answers side by side (Yes / No, 1–4). Nothing is chosen while
/// [value] is null.
class ChoiceButtons<T> extends StatelessWidget {
  const ChoiceButtons({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.expand = false,
  });

  /// Each answer's value and its words.
  final List<(T, String)> options;
  final T? value;
  final ValueChanged<T> onChanged;

  /// Share the full width instead of hugging the words.
  final bool expand;

  static const double _gap = 8;
  static const double _inset = 12; // from the sides of a button to its words
  static final TextStyle _style = AppleStyle.label.copyWith(fontSize: 16);

  @override
  Widget build(BuildContext context) {
    if (!expand) {
      final double size =
          MediaQuery.textScalerOf(context).scale(_style.fontSize!);
      return Row(
        mainAxisSize: MainAxisSize.min,
        spacing: _gap,
        children: [
          for (final (option, text) in options) _button(option, text, size),
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width =
            (constraints.maxWidth + _gap) / options.length - _gap;
        final double size = fittingFontSize(
          context,
          [for (final (_, text) in options) text],
          _style,
          width - 2 * _inset,
        );
        return Row(
          spacing: _gap,
          children: [
            for (final (option, text) in options)
              Expanded(child: _button(option, text, size)),
          ],
        );
      },
    );
  }

  Widget _button(T option, String text, double fontSize) {
    final selected = option == value;
    return _Choice(
      selected: selected,
      onTap: () => onChanged(option),
      child: AnimatedContainer(
        duration: _fade,
        constraints: const BoxConstraints(minWidth: 62, minHeight: 46),
        padding: const EdgeInsets.symmetric(horizontal: _inset, vertical: 8),
        decoration: AppleStyle.cardDecoration(
          color: selected ? AppleStyle.accent : AppleStyle.controlFill,
          radius: 14,
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              text,
              textScaler: TextScaler.noScaling,
              style: _style.copyWith(
                fontSize: fontSize,
                color: selected ? Colors.white : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Longer answers one under another, each with a radio mark. The answer is
/// its index in [options].
class OptionList extends StatelessWidget {
  const OptionList({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final List<String> options;
  final int? value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        for (final (i, text) in options.indexed)
          _Choice(
            selected: i == value,
            onTap: () => onChanged(i),
            child: AnimatedContainer(
              duration: _fade,
              constraints: const BoxConstraints(minHeight: 52),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: AppleStyle.cardDecoration(
                color: i == value ? AppleStyle.accentWash : AppleStyle.surface,
                radius: 14,
              ),
              child: Row(
                spacing: 12,
                children: [
                  _RadioMark(selected: i == value),
                  Expanded(
                    child: FittedText(
                      text,
                      style: AppleStyle.body.copyWith(height: 1.3),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _RadioMark extends StatelessWidget {
  const _RadioMark({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: _fade,
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? AppleStyle.accent : AppleStyle.outline,
          width: selected ? 7 : 1.8,
        ),
      ),
    );
  }
}

/// A number with a minus and a plus button. It always takes the same width.
class CounterField extends StatelessWidget {
  const CounterField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.max = 100,
    this.hideZero = false,
  });

  /// What is counted, for screen readers.
  final String label;
  final int value;
  final ValueChanged<int> onChanged;
  final int max;

  /// Show only the plus while the value is 0 (foods and drinks: a zero there
  /// means "not chosen", not an answer).
  final bool hideZero;

  static const double _button = 48;
  static const double _number = 30;
  static const double width = 2 * _button + _number;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? less =
        value > 0 ? () => _choose(() => onChanged(value - 1)) : null;
    final VoidCallback? more =
        value < max ? () => _choose(() => onChanged(value + 1)) : null;
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: label,
      value: '$value',
      decreasedValue: less == null ? null : '${value - 1}',
      increasedValue: more == null ? null : '${value + 1}',
      onDecrease: less,
      onIncrease: more,
      child: SizedBox(
        width: width,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (value > 0 || !hideZero) ...[
              _step(Icons.remove_rounded, less),
              SizedBox(
                width: _number,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('$value', style: AppleStyle.number),
                ),
              ),
            ],
            _step(Icons.add_rounded, more),
          ],
        ),
      ),
    );
  }

  Widget _step(IconData icon, VoidCallback? onPressed) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon, size: 22),
      style: IconButton.styleFrom(
        fixedSize: const Size.square(_button),
        minimumSize: Size.zero,
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor: AppleStyle.controlFill,
        disabledBackgroundColor: AppleStyle.controlFill,
        foregroundColor: AppleStyle.accent,
        disabledForegroundColor: AppleStyle.outline.withValues(alpha: 0.5),
      ),
    );
  }
}

/// What the two ends of a scale mean, each under its end. Where a word would
/// not fit into half of the width, the high end goes on a line of its own.
class ScaleEnds extends StatelessWidget {
  const ScaleEnds({super.key, required this.low, required this.high});

  final String low;
  final String high;

  static const double _gap = 16;

  @override
  Widget build(BuildContext context) {
    final start = Text(low, style: AppleStyle.note);
    final end = Text(high, textAlign: TextAlign.end, style: AppleStyle.note);
    return LayoutBuilder(
      builder: (context, constraints) {
        final double word =
            textWidth(context, [low, high], AppleStyle.note, longestWord: true);
        if (word > (constraints.maxWidth - _gap) / 2) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [start, end],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: _gap,
          children: [Flexible(child: start), Flexible(child: end)],
        );
      },
    );
  }
}

/// A slider from 0 to [max] in whole steps.
///
/// [value] is null until the patient sets it: the thumb then sits at 0, greyed
/// out.
///
/// Touches are read here and not by [Slider]. That one takes a value as soon
/// as a finger rests on it, so scrolling the page could leave an answer nobody
/// gave. Here only a finished tap or a drag along the slider counts.
class AnswerSlider extends StatelessWidget {
  const AnswerSlider({
    super.key,
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final int? value;
  final int max;
  final ValueChanged<int> onChanged;

  static const double thumbRadius = 13;

  @override
  Widget build(BuildContext context) {
    final color = value == null ? const Color(0xFFBDBACB) : AppleStyle.accent;
    return LayoutBuilder(
      builder: (context, constraints) {
        void choose(Offset touch) {
          final double track = constraints.maxWidth - 2 * thumbRadius;
          final double share = (touch.dx - thumbRadius) / track;
          final int chosen = (share.clamp(0, 1) * max).round();
          if (chosen != value) onChanged(chosen);
        }

        return Stack(
          children: [
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 6,
                activeTrackColor: color,
                inactiveTrackColor: AppleStyle.track,
                thumbColor: color,
                thumbShape: const RoundSliderThumbShape(
                  enabledThumbRadius: thumbRadius,
                  elevation: 0,
                  pressedElevation: 0,
                ),
                tickMarkShape: SliderTickMarkShape.noTickMark,
                padding: const EdgeInsets.symmetric(
                  horizontal: thumbRadius,
                  vertical: 11,
                ),
              ),
              child: Slider(
                value: (value ?? 0).toDouble(),
                max: max.toDouble(),
                divisions: max,
                // For screen readers.
                semanticFormatterCallback: (v) =>
                    value == null && v == 0 ? '—' : '${v.round()}',
                onChanged: (v) => onChanged(v.round()),
              ),
            ),
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTapUp: (details) => choose(details.localPosition),
                onHorizontalDragUpdate: (details) =>
                    choose(details.localPosition),
              ),
            ),
          ],
        );
      },
    );
  }
}
