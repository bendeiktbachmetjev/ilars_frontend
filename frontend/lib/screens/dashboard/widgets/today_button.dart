import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../theme/apple_style.dart';
import 'today_questionnaire_card.dart';

/// The one button of Home. It fills in today's questionnaire, then says that
/// it is filled and opens the answers again. In every [status] it has the same
/// place and size: only its color and words change.
class TodayButton extends StatelessWidget {
  const TodayButton({
    super.key,
    required this.status,
    required this.isOpening,
    required this.onPressed,
  });

  final TodayStatus status;

  /// Today's answers were tapped and are on their way.
  final bool isOpening;

  /// What a tap does in this [status], if anything.
  final VoidCallback? onPressed;

  static const Duration _change = Duration(milliseconds: 350);
  static const Widget _spinner = SizedBox.square(
    dimension: 24,
    child: CircularProgressIndicator(strokeWidth: 2.5),
  );

  static TextStyle _style(Color color) => TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    height: 1.3,
    color: color,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final Color fill = switch (status) {
      TodayStatus.loggedOut || TodayStatus.loading => AppleStyle.controlFill,
      TodayStatus.failed || TodayStatus.due => AppleStyle.accent,
      TodayStatus.filled || TodayStatus.nothingDue => AppleStyle.successWash,
    };
    final List<Widget> content = switch (status) {
      TodayStatus.loggedOut || TodayStatus.loading => const [_spinner],
      TodayStatus.failed => [Text(l10n.retry, style: _style(Colors.white))],
      TodayStatus.due => [Text(l10n.fillItNow, style: _style(Colors.white))],
      TodayStatus.filled || TodayStatus.nothingDue => [
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            const _Check(),
            Text(l10n.alreadyFilled, style: _style(AppleStyle.successText)),
          ],
        ),
        if (status == TodayStatus.filled)
          if (isOpening)
            _spinner
          else
            Text(l10n.editAnswers, style: _style(AppleStyle.accent)),
      ],
    };
    // One line at the phone's text size. Wider words are set smaller, so the
    // height does not depend on them.
    final double line = MediaQuery.textScalerOf(context).scale(17) * 1.3;
    final size = Size.fromHeight(math.max(56, line + 20));

    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: fill),
      duration: _change,
      builder: (context, color, content) => FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: color,
          disabledBackgroundColor: color,
          foregroundColor: fill == AppleStyle.accent
              ? Colors.white
              : AppleStyle.accent,
          minimumSize: size,
          maximumSize: size,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: content,
      ),
      child: AnimatedSwitcher(
        duration: _change,
        // The old words are gone before the new ones come.
        switchInCurve: const Interval(0.5, 1),
        switchOutCurve: const Interval(0.5, 1),
        child: LayoutBuilder(
          key: ValueKey(status),
          builder: (context, constraints) => FittedBox(
            fit: BoxFit.scaleDown,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              // Read aloud when it changes.
              child: Semantics(
                liveRegion: true,
                child: Row(
                  mainAxisAlignment: content.length == 1
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.spaceBetween,
                  spacing: 16,
                  children: content,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The check mark of a filled questionnaire. It grows in along with the words.
class _Check extends StatelessWidget {
  const _Check();

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 550),
      curve: const Interval(0.3, 1, curve: Curves.easeOutBack),
      builder: (context, scale, check) =>
          Transform.scale(scale: scale, child: check),
      child: const Icon(
        Icons.check_circle_rounded,
        size: 28,
        applyTextScaling: true,
        color: AppleStyle.successText,
      ),
    );
  }
}
