import 'package:flutter/material.dart';

/// The page of a questionnaire. It closes with `true` once the answers are
/// sent.
class QuestionnaireRoute extends MaterialPageRoute<bool> {
  QuestionnaireRoute({
    required super.builder,
    required this.onSentAfterLeaving,
  });

  /// The patient left while the answers were being sent, and they arrived.
  final VoidCallback onSentAfterLeaving;

  /// The page closes by itself, so it takes the taps until it is gone: one tap
  /// too many on Submit must not open what is under it.
  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return AbsorbPointer(
      absorbing: animation.status == AnimationStatus.reverse,
      child: super.buildTransitions(
        context,
        animation,
        secondaryAnimation,
        child,
      ),
    );
  }
}
