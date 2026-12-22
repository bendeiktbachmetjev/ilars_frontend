import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/api_error.dart';
import '../../../services/api_service.dart';
import '../../../theme/apple_style.dart';
import 'pill_button.dart';

/// Login form embedded on the dashboard when no patient code is stored yet.
///
/// Logic is intentionally kept 1:1 with the original implementation — only
/// the visual shell has changed.
class InlineLoginForm extends StatefulWidget {
  const InlineLoginForm({super.key, required this.onLoginSuccess});

  final VoidCallback onLoginSuccess;

  @override
  State<InlineLoginForm> createState() => _InlineLoginFormState();
}

class _InlineLoginFormState extends State<InlineLoginForm> {
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  bool _agreedToTerms = false;
  bool _agreedToPromos = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _codeController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit(AppLocalizations l10n) async {
    final code = _codeController.text.trim();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.enterPatientCodeFirst)),
      );
      return;
    }

    if (!_agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.acceptTermsToLogIn)),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final api = ApiService();

      // 1. Validate the code
      final validateResponse = await api.validatePatientCode(patientCode: code);
      if (validateResponse['status'] != 'ok') {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.errorCodeNotFound),
            backgroundColor: Colors.red[700],
          ),
        );
        setState(() {
          _isSubmitting = false;
        });
        return;
      }

      // 2. Update the profile with email and consents. The server replaces all
      // of them, and an empty optional field is no wish to delete anything:
      // without a new email the stored one and its consent stay. To withdraw
      // them the patient unsubscribes in the profile.
      String? email = _emailController.text.trim();
      var agreedToPromos = _agreedToPromos;
      if (email.isEmpty) {
        final stored = await api.getPatientProfile(patientCode: code);
        email = stored['email'] as String?;
        agreedToPromos = agreedToPromos || stored['agreed_to_promos'] == true;
      }
      await api.updatePatientProfile(
        patientCode: code,
        email: email,
        agreedToTerms: _agreedToTerms,
        agreedToPromos: agreedToPromos,
      );

      // 3. Save the code locally
      await api.savePatientCode(code);

      // 4. Trigger dashboard reload
      widget.onLoginSuccess();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(apiErrorText(l10n, e)),
          backgroundColor: Colors.red[700],
        ),
      );
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: AppleStyle.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.pleaseSetPatientCode,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppleStyle.primaryText,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _codeController,
            decoration: AppleStyle.appleInputDecoration(
              l10n.enterYourCode,
              label: l10n.patientCode,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: AppleStyle.appleInputDecoration(
              l10n.emailOptional,
              label: l10n.emailAddress,
            ),
          ),
          const SizedBox(height: 10),
          CheckboxListTile(
            title: Text(
              l10n.agreeToTerms,
              style: const TextStyle(fontSize: 14),
            ),
            value: _agreedToTerms,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: AppleStyle.accent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onChanged: (bool? value) {
              setState(() {
                _agreedToTerms = value ?? false;
              });
            },
          ),
          CheckboxListTile(
            title: Text(
              l10n.agreeToPromos,
              style: const TextStyle(fontSize: 14),
            ),
            value: _agreedToPromos,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: AppleStyle.accent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onChanged: (bool? value) {
              setState(() {
                _agreedToPromos = value ?? false;
              });
            },
          ),
          const SizedBox(height: 16),
          PillButton(
            label: l10n.logIn,
            icon: _isSubmitting ? null : Icons.arrow_forward_rounded,
            onPressed: _isSubmitting ? () {} : () => _submit(l10n),
            style: PillButtonStyle.primary,
          ),
          if (_isSubmitting) ...[
            const SizedBox(height: 12),
            const Center(
              child: SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
