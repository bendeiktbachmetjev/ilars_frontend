import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import 'widgets/legal_text.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context)!.privacyPolicy)),
      body: const LegalText(
        asset: 'assets/legal/privacy_policy.md',
        loadError: 'Failed to load Privacy Policy.',
      ),
    );
  }
}
