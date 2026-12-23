import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/api_error.dart';
import '../../../services/api_service.dart';
import '../../../theme/apple_style.dart';
import '../../../widgets/fitted_text.dart';
import '../../../widgets/screen_headline.dart';
import '../../../widgets/show_message.dart';
import '../../profile/privacy_policy_screen.dart';
import '../../profile/terms_of_use_screen.dart';
import 'pill_button.dart';

/// Login form embedded on the dashboard when no patient code is stored yet.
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
      ScaffoldMessenger.of(context).showMessage(l10n.enterPatientCodeFirst);
      return;
    }

    if (!_agreedToTerms) {
      ScaffoldMessenger.of(context).showMessage(l10n.acceptTermsToLogIn);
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
        ScaffoldMessenger.of(context)
            .showMessage(l10n.errorCodeNotFound, color: Colors.red[700]);
        setState(() {
          _isSubmitting = false;
        });
        return;
      }

      // 2. Update the profile with email and consents. An email is only for the
      // letters: typed without their tick, it is not sent. The server replaces
      // all of them, and an empty optional field is no wish to delete anything:
      // without a new email the stored one and its consent stay. To withdraw
      // them the patient unsubscribes in the profile.
      String? email = _agreedToPromos ? _emailController.text.trim() : '';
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
      ScaffoldMessenger.of(context)
          .showMessage(apiErrorText(l10n, e), color: Colors.red[700]);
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
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
          decoration: AppleStyle.cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _field(l10n.patientCode, _codeController),
              const SizedBox(height: 14),
              _field(
                l10n.emailOptional,
                _emailController,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 10),
              _consent(
                l10n.agreeToTerms,
                _agreedToTerms,
                (value) => _agreedToTerms = value,
              ),
              Padding(
                // Under the words of the consent.
                padding: const EdgeInsets.only(left: 52),
                child: Wrap(
                  spacing: 20,
                  children: [
                    _link(l10n.termsOfUse, const TermsOfUseScreen()),
                    _link(l10n.privacyPolicy, const PrivacyPolicyScreen()),
                  ],
                ),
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
          onPressed: () => _submit(l10n),
          style: PillButtonStyle.primary,
          busy: _isSubmitting,
        ),
      ],
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    TextInputType? keyboardType,
  }) {
    // Merged, so that a screen reader names the field.
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          FittedText(label, style: AppleStyle.label.copyWith(fontSize: 15)),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            decoration: AppleStyle.appleInputDecoration(),
          ),
        ],
      ),
    );
  }

  /// Opens one of the texts that the patient agrees to.
  Widget _link(String text, Widget screen) {
    return TextButton(
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (context) => screen),
      ),
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        minimumSize: const Size(0, 44),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: FittedText(text),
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
