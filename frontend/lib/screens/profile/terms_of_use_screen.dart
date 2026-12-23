import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import 'widgets/legal_text.dart';

class TermsOfUseScreen extends StatelessWidget {
  const TermsOfUseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(AppLocalizations.of(context)!.termsOfUse),
        ),
      ),
      body: const LegalText(
        name: 'terms_of_use',
        loadError: 'Failed to load Terms of Use.',
      ),
    );
  }
}
