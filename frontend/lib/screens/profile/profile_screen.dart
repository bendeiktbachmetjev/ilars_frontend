import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../services/api_error.dart';
import '../../services/api_service.dart';
import '../../services/app_language.dart';
import '../../theme/apple_style.dart';
import '../../widgets/content_width.dart';
import '../../widgets/fitted_text.dart';
import '../../widgets/segmented_control.dart';
import '../../widgets/show_message.dart';
import '../dashboard/widgets/pill_button.dart';
import 'privacy_policy_screen.dart';
import 'terms_of_use_screen.dart';
import 'widgets/profile_list_tile.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.onPatientCodeChanged});

  final VoidCallback? onPatientCodeChanged;

  @override
  State<ProfileScreen> createState() => ProfileScreenState();
}

class ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  String? _savedCode;
  String? _email;
  bool _agreedToPromos = false;
  bool _loading = true;

  // Each load gets a number; only the newest one may change the screen.
  int _loadNumber = 0;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  @override
  void dispose() {
    _codeController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> loadProfile() async {
    final number = ++_loadNumber;
    final code = await ApiService().getPatientCode();
    // What is known about this patient stays if the server cannot be asked.
    String? email = code == _savedCode ? _email : null;
    bool promos = code == _savedCode && _agreedToPromos;

    if (code != null && code.isNotEmpty) {
      try {
        final profile = await ApiService().getPatientProfile(patientCode: code);
        if (profile['status'] == 'ok') {
          email = profile['email'] as String?;
          promos = profile['agreed_to_promos'] == true;
        }
      } catch (e) {
        debugPrint('Failed to load profile: $e');
      }
    }

    if (!mounted || number != _loadNumber) return;
    setState(() {
      _savedCode = code;
      _email = email;
      _agreedToPromos = promos;
      _codeController.text = code ?? '';
      _emailController.text = email ?? '';
      _loading = false;
    });
  }

  /// Says what went wrong and gives the screen back.
  void _showProblem(String text) {
    ScaffoldMessenger.of(context).showMessage(text, color: Colors.red[700]);
    setState(() => _loading = false);
  }

  Future<void> _unsubscribe() async {
    if (_savedCode == null) return;
    final l10n = AppLocalizations.of(context)!;

    setState(() => _loading = true);
    try {
      final api = ApiService();
      final response = await api.unsubscribePatient(patientCode: _savedCode!);
      if (!mounted) return;

      if (response['status'] == 'ok') {
        ScaffoldMessenger.of(context).showMessage(l10n.unsubscribed);
        // The server forgets the email together with the consent.
        _email = null;
        _agreedToPromos = false;
        await loadProfile();
      } else {
        _showProblem(l10n.errorServer);
      }
    } catch (e) {
      if (mounted) _showProblem(apiErrorText(l10n, e));
    }
  }

  Future<void> _subscribe() async {
    if (_savedCode == null) return;
    final l10n = AppLocalizations.of(context)!;
    final email = _emailController.text.trim();
    if (email.isEmpty) return _showProblem(l10n.enterEmailFirst);

    setState(() => _loading = true);
    try {
      final api = ApiService();
      final response = await api.subscribePatient(
        patientCode: _savedCode!,
        email: email,
      );
      if (!mounted) return;

      if (response['status'] == 'ok') {
        ScaffoldMessenger.of(context).showMessage(l10n.subscribed);
        _email = email;
        _agreedToPromos = true;
        await loadProfile();
      } else {
        _showProblem(l10n.errorServer);
      }
    } catch (e) {
      if (mounted) _showProblem(apiErrorText(l10n, e));
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    final code = _codeController.text.trim();
    if (code.isEmpty) return _showProblem(l10n.enterPatientCodeFirst);

    setState(() {
      _loading = true;
    });

    try {
      final api = ApiService();
      final response = await api.validatePatientCode(patientCode: code);
      if (response['status'] != 'ok') {
        if (mounted) _showProblem(l10n.errorCodeNotFound);
        return;
      }

      await api.savePatientCode(code);
      // At once: the dashboard still shows the previous patient.
      widget.onPatientCodeChanged?.call();
      await loadProfile();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showMessage(l10n.patientCodeSaved);
    } catch (e) {
      if (mounted) _showProblem(apiErrorText(l10n, e));
    }
  }

  Future<void> _clear() async {
    await ApiService().clearPatientCode();
    await loadProfile();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showMessage(AppLocalizations.of(context)!.patientCodeCleared);
    if (widget.onPatientCodeChanged != null) {
      widget.onPatientCodeChanged!();
    }
  }

  // ---- Visual helpers ------------------------------------------------------

  Widget _buildCard({required String title, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppleStyle.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [Text(title, style: AppleStyle.title), ...children],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final language = Localizations.localeOf(context);
    if (_loading) {
      return Material(
        color: AppleStyle.surface,
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    return Material(
      color: AppleStyle.surface,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: ContentWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                _buildCard(
                  title: l10n.patientCode,
                  children: [
                    TextField(
                      controller: _codeController,
                      decoration:
                          AppleStyle.appleInputDecoration(l10n.enterYourCode),
                    ),
                    PillButton(
                      label: l10n.save,
                      onPressed: _save,
                      // Signed in already, nothing here needs doing.
                      style: _savedCode == null
                          ? PillButtonStyle.primary
                          : PillButtonStyle.secondary,
                    ),
                  ],
                ),

                // ---- Email / Promotions card (only when signed in) -------
                if (_savedCode != null)
                  _buildCard(
                    title: l10n.emailAddress,
                    children: [
                      if (_email?.isNotEmpty == true)
                        Row(
                          spacing: 10,
                          children: [
                            const Icon(
                              Icons.mail_outline_rounded,
                              size: 22,
                              color: AppleStyle.accent,
                            ),
                            Expanded(
                              child:
                                  FittedText(_email!, style: AppleStyle.body),
                            ),
                          ],
                        ),
                      if (_agreedToPromos)
                        PillButton(
                          label: l10n.unsubscribePromos,
                          onPressed: _loading ? () {} : _unsubscribe,
                          style: PillButtonStyle.secondary,
                        )
                      else ...[
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: AppleStyle.appleInputDecoration(
                              l10n.emailAddress),
                        ),
                        PillButton(
                          label: l10n.subscribePromos,
                          onPressed: _loading ? () {} : _subscribe,
                          style: PillButtonStyle.secondary,
                        ),
                      ],
                    ],
                  ),

                _buildCard(
                  title: l10n.language,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(
                        end: appLanguages
                            .indexWhere((l) => l.$1 == language)
                            .toDouble(),
                      ),
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      builder: (context, position, _) => SegmentedControl(
                        segments: [
                          for (final (_, name) in appLanguages) (null, name),
                        ],
                        position: position,
                        onSelected: (i) =>
                            chooseAppLanguage(appLanguages[i].$1),
                      ),
                    ),
                  ],
                ),

                // ---- Legal list card -------------------------------------
                Material(
                  color: AppleStyle.card,
                  borderRadius: BorderRadius.circular(22),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      ProfileListTile(
                        leadingIcon: Icons.description_outlined,
                        label: l10n.termsOfUse,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const TermsOfUseScreen(),
                            ),
                          );
                        },
                      ),
                      const Divider(indent: 52),
                      ProfileListTile(
                        leadingIcon: Icons.shield_outlined,
                        label: l10n.privacyPolicy,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const PrivacyPolicyScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                if (_savedCode != null)
                  PillButton(
                    label: l10n.logout,
                    onPressed: _clear,
                    style: PillButtonStyle.destructive,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
