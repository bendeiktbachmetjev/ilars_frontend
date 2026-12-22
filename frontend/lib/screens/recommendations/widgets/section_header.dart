import 'package:flutter/material.dart';
import '../../../theme/apple_style.dart';
import '../../../widgets/fitted_text.dart';

/// Title above a group of cards, with an optional pill (e.g. "about 30 min").
/// Carries its own spacing: 28 px above, 12 px below.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.badge});

  final String title;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 28, 4, 12),
      // A Wrap lets the pill drop under the title at large text sizes.
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Semantics(
            header: true,
            child: FittedText(title, style: AppleStyle.title),
          ),
          if (badge != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: AppleStyle.cardDecoration(
                color: AppleStyle.accentWash,
                radius: 999,
              ),
              child: Text(
                badge!,
                style: AppleStyle.label.copyWith(
                  fontSize: 13,
                  color: AppleStyle.accent,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
