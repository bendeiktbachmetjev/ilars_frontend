import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../models/recommendations.dart';
import '../../../theme/apple_style.dart';
import '../../../widgets/fitted_text.dart';
import 'badges.dart';
import 'motion.dart';

Widget _tipRow(Widget badge, RecTip tip) {
  return BadgeRow(
    badge: badge,
    title: FittedText(tip.title, style: AppleStyle.label),
    below: tip.detail == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: 4),
            child: FittedText(tip.detail!, style: AppleStyle.detail),
          ),
  );
}

/// Opening card of the nutrition page: the first paragraph clamped to three
/// lines, with "Read more" unfolding the whole introduction.
class IntroCard extends StatefulWidget {
  const IntroCard({super.key, required this.paragraphs});

  final List<String> paragraphs;

  @override
  State<IntroCard> createState() => _IntroCardState();
}

class _IntroCardState extends State<IntroCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      decoration: AppleStyle.cardDecoration(),
      // Less at the bottom: the 44 px tall button brings its own air.
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedSize(
            duration: motionDuration(context, 240),
            curve: Curves.easeInOutCubic,
            alignment: Alignment.topLeft,
            // Full width in both states, so only the height animates.
            child: SizedBox(
              width: double.infinity,
              child: _expanded
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        for (final paragraph in widget.paragraphs)
                          Text(paragraph, style: AppleStyle.detail),
                      ],
                    )
                  : Text(
                      widget.paragraphs.first,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppleStyle.detail,
                    ),
            ),
          ),
          Semantics(
            expanded: _expanded,
            child: TextButton(
              onPressed: () => setState(() => _expanded = !_expanded),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 44),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(_expanded ? l10n.recShowLess : l10n.recReadMore),
            ),
          ),
        ],
      ),
    );
  }
}

/// A tip with its title and detail always visible: the numbered nutrition
/// tips, and the closing note on bringing foods back.
class TipCard extends StatelessWidget {
  const TipCard({super.key, required this.badge, required this.tip});

  final Widget badge;
  final RecTip tip;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppleStyle.cardDecoration(),
      padding: const EdgeInsets.all(18),
      child: _tipRow(badge, tip),
    );
  }
}

/// The exercise programme's goals, at the top of the movement page.
class GoalsCard extends StatelessWidget {
  const GoalsCard({super.key, required this.title, required this.goals});

  final String title;
  final List<RecTip> goals;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppleStyle.cardDecoration(),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(title, style: AppleStyle.title),
          for (final goal in goals)
            _tipRow(const IconBadge(icon: Icons.flag_rounded, size: 32), goal),
        ],
      ),
    );
  }
}
