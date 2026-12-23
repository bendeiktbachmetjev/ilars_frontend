import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../../../theme/apple_style.dart';
import '../../../widgets/content_width.dart';
import '../../../widgets/fitted_text.dart';

/// A legal text in the language of the app, for example
/// `assets/legal/terms_of_use_lt.md`. The words are those of www.ilars.eu.
/// One line of the file is one paragraph: "## " starts a heading, "- " an item
/// of a list, and ** stands around what is bold.
class LegalText extends StatelessWidget {
  const LegalText({super.key, required this.name, required this.loadError});

  final String name;

  /// Shown when the text cannot be read.
  final String loadError;

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    return FutureBuilder<String>(
      future: rootBundle.loadString('assets/legal/${name}_$language.md'),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              loadError,
              style: AppleStyle.body.copyWith(
                color: AppleStyle.destructiveText,
              ),
            ),
          );
        }
        final paragraphs = (snapshot.data ?? '')
            .split('\n')
            .where((line) => line.trim().isNotEmpty);
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          child: ContentWidth(
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: AppleStyle.cardDecoration(),
              child: SelectionArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [for (final line in paragraphs) _paragraph(line)],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _paragraph(String line) {
    if (line.startsWith('## ')) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Semantics(
          header: true,
          child: FittedText(line.substring(3), style: AppleStyle.title),
        ),
      );
    }
    final isItem = line.startsWith('- ');
    final pieces = (isItem ? line.substring(2) : line).split('**');
    final text = LayoutBuilder(
      builder: (context, constraints) => Text.rich(
        TextSpan(
          children: [
            for (final (i, piece) in pieces.indexed)
              TextSpan(
                text: piece,
                // Every second piece stood between two **.
                style: i.isOdd
                    ? const TextStyle(fontWeight: FontWeight.w600)
                    : null,
              ),
          ],
        ),
        textScaler: TextScaler.noScaling,
        style: AppleStyle.body.copyWith(
          // As in FittedText, but an e-mail address may go on on the next line.
          fontSize: fittingFontSize(
            context,
            pieces.map((piece) => piece.replaceAll(RegExp(r'\S+@\S+'), '')),
            AppleStyle.body,
            constraints.maxWidth,
            longestWord: true,
          ),
        ),
      ),
    );
    if (!isItem) return text;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        const ExcludeSemantics(child: Text('•', style: AppleStyle.body)),
        Expanded(child: text),
      ],
    );
  }
}
