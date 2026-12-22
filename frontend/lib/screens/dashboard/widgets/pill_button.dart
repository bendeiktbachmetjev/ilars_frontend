import 'package:flutter/material.dart';
import '../../../theme/apple_style.dart';

/// Visual variants for [PillButton].
enum PillButtonStyle {
  /// Solid accent. The one main action on a screen.
  primary,

  /// Light accent tint. Secondary actions (edit, unlock, subscribe).
  secondary,

  /// No fill, red text (log out, unsubscribe).
  destructive,
}

/// Full-width rounded button shared by all screens. It grows with its text
/// instead of clipping it.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.style,
    this.icon,
  });

  final String label;
  final IconData? icon;
  final VoidCallback onPressed;
  final PillButtonStyle style;

  @override
  Widget build(BuildContext context) {
    final (Color fill, Color text) = switch (style) {
      PillButtonStyle.primary => (AppleStyle.accent, Colors.white),
      PillButtonStyle.secondary => (AppleStyle.accentWash, AppleStyle.accent),
      PillButtonStyle.destructive => (
        Colors.transparent,
        AppleStyle.destructiveText,
      ),
    };
    final bool primary = style == PillButtonStyle.primary;
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: fill,
        foregroundColor: text,
        minimumSize: Size(double.infinity, primary ? 56 : 50),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 8,
        children: [
          if (icon != null) Icon(icon, size: 20),
          Flexible(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: primary
                  ? const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}
