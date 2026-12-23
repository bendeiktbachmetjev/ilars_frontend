import 'package:flutter/material.dart';
import '../../../theme/apple_style.dart';

/// Tinted square with a number, for tips and exercises. Grows with very
/// large text instead of clipping the digit.
class NumberBadge extends StatelessWidget {
  const NumberBadge({super.key, required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
      alignment: Alignment.center,
      decoration: AppleStyle.cardDecoration(
        color: AppleStyle.accentWash,
        radius: 10,
      ),
      child: Text(
        '$number',
        style: AppleStyle.number.copyWith(
          fontSize: 15,
          color: AppleStyle.accent,
        ),
      ),
    );
  }
}

/// Tinted square holding an icon.
class IconBadge extends StatelessWidget {
  const IconBadge({super.key, required this.icon, this.size = 40});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: AppleStyle.cardDecoration(
        color: AppleStyle.accentWash,
        radius: size * 0.32,
      ),
      child: Icon(icon, color: AppleStyle.accent, size: size * 0.52),
    );
  }
}

/// In a baseline-aligned row, centres [child] on the first line of the title
/// beside it, at every text size. An empty line of title-sized text, centred
/// on the child, gives it that baseline; an icon's own sits at its bottom.
class TitleLineCentered extends StatelessWidget {
  const TitleLineCentered({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        child,
        const Text('', style: AppleStyle.label),
      ],
    );
  }
}

/// A badge beside a title, with optional content under the title. The badge
/// stays centred on the title's first line.
class BadgeRow extends StatelessWidget {
  const BadgeRow({
    super.key,
    required this.badge,
    required this.title,
    this.below,
  });

  final Widget badge;
  final Widget title;
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        TitleLineCentered(child: badge),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [title, if (below != null) below!],
          ),
        ),
      ],
    );
  }
}
