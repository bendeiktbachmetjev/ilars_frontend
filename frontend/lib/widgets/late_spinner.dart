import 'package:flutter/material.dart';

/// A spinner that comes into view only if the loading takes a while, so that a
/// quick one does not flicker.
class LateSpinner extends StatelessWidget {
  const LateSpinner({super.key});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: const Interval(0.6, 1),
      builder: (context, opacity, spinner) =>
          Opacity(opacity: opacity, child: spinner),
      child: const CircularProgressIndicator(),
    );
  }
}
