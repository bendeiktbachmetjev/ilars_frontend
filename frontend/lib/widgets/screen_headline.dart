import 'package:flutter/material.dart';

import '../theme/apple_style.dart';

/// The large line that says what a screen is about. It is big already, so a
/// large text setting enlarges it only a little: its long words stay whole.
class ScreenHeadline extends StatelessWidget {
  const ScreenHeadline(this.text, {super.key, this.style = AppleStyle.headline});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Semantics(
        header: true,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.25,
          child: Text(text, style: style),
        ),
      ),
    );
  }
}
