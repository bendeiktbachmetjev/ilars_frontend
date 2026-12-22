import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/api_service.dart';
import '../../../theme/apple_style.dart';
import '../../../widgets/fitted_text.dart';
import '../../../widgets/screen_headline.dart';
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

  Future<void> _submit(AppLocalizations l10n) async {
    final code = _codeController.text.trim();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.error('Please enter a patient code'))),
      );
      return;
    }

    if (!_agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.error(l10n.agreeToTerms))),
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
            content: Text(validateResponse['detail'] != null
                ? l10n.error(validateResponse['detail'])
                : l10n.error('Invalid patient code')),
            backgroundColor: Colors.red[700],
          ),
        );
        setState(() {
          _isSubmitting = false;
        });
        return;
      }

      // 2. Update the profile with email and consents
      final email = _emailController.text.trim();
      await api.updatePatientProfile(
        patientCode: code,
        email: email.isEmpty ? null : email,
        agreedToTerms: _agreedToTerms,
        agreedToPromos: _agreedToPromos,
      );

      // 3. Save the code locally
      await api.savePatientCode(code);

      // 4. Trigger dashboard reload
      widget.onLoginSuccess();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.error(e.toString())),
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ScreenHeadline(l10n.enterYourCode),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
          decoration: AppleStyle.cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
                  label: l10n.emailOptional,
                ),
              ),
              const SizedBox(height: 10),
              _consent(
                l10n.agreeToTerms,
                _agreedToTerms,
                (value) => _agreedToTerms = value,
              ),
              _consent(
                l10n.agreeToPromos,
                _agreedToPromos,
                (value) => _agreedToPromos = value,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        PillButton(
          label: l10n.logIn,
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
    );
  }

  Widget _consent(String text, bool value, ValueChanged<bool> onChanged) {
    return CheckboxListTile(
      title: FittedText(text, style: AppleStyle.body.copyWith(fontSize: 15)),
      value: value,
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      // The box stands at the edge of the fields, by the first line.
      titleAlignment: ListTileTitleAlignment.top,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
      minLeadingWidth: 0,
      horizontalTitleGap: 20,
      minVerticalPadding: 12,
      activeColor: AppleStyle.accent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onChanged: (value) => setState(() => onChanged(value ?? false)),
    );
  }
}
