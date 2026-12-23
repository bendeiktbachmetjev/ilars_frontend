import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import 'widgets/legal_text.dart';

class TermsOfUseScreen extends StatelessWidget {
  const TermsOfUseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context)!.termsOfUse)),
      body: const LegalText(
        asset: 'assets/legal/terms_of_use.md',
        loadError: 'Failed to load Terms of Use.',
      ),
    );
  }
}
