import 'package:flutter/material.dart';

import '../theme/apple_style.dart';

/// Centers [child] and stops it from growing too wide on a tablet.
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppleStyle.maxContentWidth),
        child: child,
      ),
    );
  }
}
