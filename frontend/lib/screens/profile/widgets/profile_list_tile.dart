import 'package:flutter/material.dart';
import '../../../theme/apple_style.dart';
import '../../../widgets/fitted_text.dart';

/// iOS-style list row: icon + label + chevron.
class ProfileListTile extends StatelessWidget {
  const ProfileListTile({
    super.key,
    required this.leadingIcon,
    required this.label,
    required this.onTap,
  });

  final IconData leadingIcon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(
          spacing: 12,
          children: [
            Icon(leadingIcon, size: 22, color: AppleStyle.accent),
            Expanded(child: FittedText(label, style: AppleStyle.body)),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppleStyle.outline,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
