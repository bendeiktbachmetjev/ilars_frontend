import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../../../theme/apple_style.dart';
import '../../../widgets/content_width.dart';

/// A legal text from the assets, one paragraph per line of the file.
class LegalText extends StatelessWidget {
  const LegalText({super.key, required this.asset, required this.loadError});

  final String asset;

  /// Shown when the text cannot be read.
  final String loadError;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: rootBundle.loadString(asset),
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
                  children: [
                    for (final line in paragraphs)
                      Text(line, style: AppleStyle.body),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
