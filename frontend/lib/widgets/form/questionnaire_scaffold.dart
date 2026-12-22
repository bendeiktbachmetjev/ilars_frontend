import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../screens/dashboard/widgets/pill_button.dart';
import '../../theme/apple_style.dart';
import '../content_width.dart';
import '../fitted_text.dart';
import 'answer_fields.dart';

/// The frame the four questionnaires share: a title, a note on the time the
/// questions are about, the questions, and Submit always in reach below.
class QuestionnaireScaffold extends StatelessWidget {
  const QuestionnaireScaffold({
    super.key,
    required this.title,
    this.note,
    required this.children,
    required this.onSubmit,
    required this.submitting,
  });

  final String title;
  final String? note;

  /// Usually [FormCard]s; they get even gaps between them.
  final List<Widget> children;
  final VoidCallback onSubmit;

  /// The answers are on their way to the server.
  final bool submitting;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppleStyle.surface,
      appBar: AppBar(
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(title)),
      ),
      body: SafeArea(
        bottom: false,
        // Not a lazy list: scrollToFirstMissing must find every question.
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          child: ContentWidth(
            // An answer changed now would be lost: the old ones are being sent.
            child: AbsorbPointer(
              absorbing: submitting,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [if (note != null) _Note(note!), ...children],
              ),
            ),
          ),
        ),
      ),
      // In this slot, messages float above the button instead of over it.
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppleStyle.surface,
          border: Border(top: BorderSide(color: AppleStyle.track)),
        ),
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: ContentWidth(
              child: PillButton(
                label: AppLocalizations.of(context)!.submit,
                onPressed: onSubmit,
                style: PillButtonStyle.primary,
                busy: submitting,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppleStyle.cardDecoration(
        color: AppleStyle.accentWash,
        radius: 16,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          const Icon(Icons.event_rounded, size: 22, color: AppleStyle.accent),
          Expanded(
            child: Text(
              text,
              style: AppleStyle.body.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// White card with a hairline between its [children].
class FormCard extends StatelessWidget {
  const FormCard({super.key, required this.children});

  final List<Widget> children;

  /// From the sides of the card to what is in it.
  static const double inset = 18;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppleStyle.cardDecoration(),
      padding: const EdgeInsets.symmetric(horizontal: inset, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0) const Divider(height: 1, color: AppleStyle.track),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: child,
            ),
          ],
        ],
      ),
    );
  }
}

/// The words of a question. [missing] marks it after a submit without an
/// answer to it.
class QuestionLabel extends StatelessWidget {
  const QuestionLabel(this.text, {super.key, this.missing = false});

  final String text;
  final bool missing;

  @override
  Widget build(BuildContext context) {
    // A second line holds examples ("e.g. work, study").
    final [title, ...examples] = text.split('\n');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        if (missing)
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.error_outline_rounded,
              size: 20,
              color: AppleStyle.destructiveText,
            ),
          ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              FittedText(
                title,
                style: AppleStyle.label.copyWith(
                  color: missing ? AppleStyle.destructiveText : null,
                ),
              ),
              for (final line in examples) Text(line, style: AppleStyle.note),
            ],
          ),
        ),
      ],
    );
  }
}

/// A short question with its [answer] beside it, or below it where the
/// screen is narrow for the size of the text.
class FormRow extends StatelessWidget {
  const FormRow({
    super.key,
    required this.label,
    required this.answer,
    this.missing = false,
  });

  final String label;
  final Widget answer;
  final bool missing;

  @override
  Widget build(BuildContext context) {
    final question = QuestionLabel(label, missing: missing);
    // Not scale(340): Android enlarges only sizes that text has.
    final double fontSize = AppleStyle.label.fontSize!;
    final double enlarged =
        MediaQuery.textScalerOf(context).scale(fontSize) / fontSize;
    if (MediaQuery.sizeOf(context).width < 340 * enlarged) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [question, answer],
      );
    }
    return Row(spacing: 12, children: [Expanded(child: question), answer]);
  }
}

/// A question with its [answer] below it.
class Question extends StatelessWidget {
  const Question({
    super.key,
    required this.label,
    required this.answer,
    this.missing = false,
  });

  final String label;
  final Widget answer;
  final bool missing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [QuestionLabel(label, missing: missing), answer],
    );
  }
}

/// A question answered on a slider from 0 to [max], with the chosen number
/// ("—" until there is one) and, where the questionnaire says it, what the two
/// ends mean.
class SliderQuestion extends StatelessWidget {
  const SliderQuestion({
    super.key,
    required this.label,
    required this.value,
    required this.max,
    this.lowEnd,
    this.highEnd,
    required this.onChanged,
    this.missing = false,
  });

  final String label;
  final int? value;
  final int max;
  final String? lowEnd;
  final String? highEnd;
  final ValueChanged<int> onChanged;
  final bool missing;

  @override
  Widget build(BuildContext context) {
    // Merged, so that a screen reader names the question on its slider.
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(child: QuestionLabel(label, missing: missing)),
              ExcludeSemantics(
                child: Text(
                  value?.toString() ?? '—',
                  style: AppleStyle.number.copyWith(
                    height: 1,
                    color: value == null ? AppleStyle.secondaryText : null,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          AnswerSlider(value: value, max: max, onChanged: onChanged),
          ScaleEnds(
            low: lowEnd == null ? '0' : '0 – $lowEnd',
            high: highEnd == null ? '$max' : '$max – $highEnd',
          ),
        ],
      ),
    );
  }
}

/// Heading over a card that asks about one subject (drinks, food).
class FormHeading extends StatelessWidget {
  const FormHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 12),
      child: Semantics(
        header: true,
        child: FittedText(text, style: AppleStyle.title),
      ),
    );
  }
}

/// Brings the first question marked as missing into view. Call it after the
/// `setState` that marks them; [context] is the questionnaire's own.
void scrollToFirstMissing(BuildContext context) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!context.mounted) return;
    Element? first;
    void visit(Element element) {
      if (first != null) return;
      final widget = element.widget;
      if (widget is QuestionLabel && widget.missing) {
        first = element;
      } else {
        element.visitChildren(visit);
      }
    }

    context.visitChildElements(visit);
    if (first == null) return;
    Scrollable.ensureVisible(
      first!,
      alignment: 0.1,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  });
}
