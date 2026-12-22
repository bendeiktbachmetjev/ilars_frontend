import 'package:flutter/material.dart';

import '../screens/dashboard/widgets/pill_button.dart';
import '../theme/apple_style.dart';
import 'content_width.dart';

/// The bottom edge of a screen with its main [button]: the page scrolls above
/// it, and the button stays in reach of the thumb.
class BottomAction extends StatelessWidget {
  const BottomAction(this.button, {super.key});

  final PillButton button;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppleStyle.surface,
        border: Border(top: BorderSide(color: AppleStyle.track)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: ContentWidth(child: button),
        ),
      ),
    );
  }
}
