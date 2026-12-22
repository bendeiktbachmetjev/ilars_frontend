import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../services/api_error.dart';
import '../../services/api_service.dart';
import '../../theme/apple_style.dart';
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), backgroundColor: Colors.red[700]),
    );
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.unsubscribed)),
        );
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.subscribed)),
        );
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.patientCodeSaved)),
      );
    } catch (e) {
      if (mounted) _showProblem(apiErrorText(l10n, e));
    }
  }

  Future<void> _clear() async {
    await ApiService().clearPatientCode();
    await loadProfile();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context)!.patientCodeCleared)),
    );
    if (widget.onPatientCodeChanged != null) {
      widget.onPatientCodeChanged!();
    }
  }

  // ---- Visual helpers ------------------------------------------------------

  Widget _buildCardTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppleStyle.primaryText,
          letterSpacing: -0.3,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ---- Patient code card ------------------------------------
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: AppleStyle.cardDecoration(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildCardTitle(l10n.patientCode),
                    TextField(
                      controller: _codeController,
                      decoration:
                          AppleStyle.appleInputDecoration(l10n.enterYourCode),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: PillButton(
                            label: l10n.save,
                            onPressed: _save,
                            style: PillButtonStyle.primary,
                            height: 48,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: PillButton(
                            label: l10n.logout,
                            onPressed: _clear,
                            icon: Icons.logout_rounded,
                            style: PillButtonStyle.secondary,
                            height: 48,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ---- Email / Promotions card (only when signed in) ---------
              if (_savedCode != null) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: AppleStyle.cardDecoration(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildCardTitle(l10n.emailAddress),
                      if (_email?.isNotEmpty == true) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: AppleStyle.inputFill,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.mail_outline_rounded,
                                size: 18,
                                color: AppleStyle.accent,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _email!,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: AppleStyle.primaryText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (_agreedToPromos) ...[
                        PillButton(
                          label: l10n.unsubscribePromos,
                          onPressed: _loading ? () {} : _unsubscribe,
                          icon: Icons.unsubscribe_rounded,
                          style: PillButtonStyle.destructive,
                          height: 48,
                        ),
                      ] else ...[
                        Text(
                          l10n.subscribePromos,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppleStyle.secondaryText,
                            letterSpacing: -0.1,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: AppleStyle.appleInputDecoration(
                              l10n.emailAddress),
                        ),
                        const SizedBox(height: 12),
                        PillButton(
                          label: l10n.subscribePromos,
                          onPressed: _loading ? () {} : _subscribe,
                          style: PillButtonStyle.primary,
                          height: 48,
                        ),
                      ],
                    ],
                  ),
                ),
              ],

              // ---- Legal list card ---------------------------------------
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                decoration: AppleStyle.cardDecoration(),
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
                    const Divider(
                      height: 1,
                      thickness: 0.5,
                      indent: 56,
                      color: Color(0xFFE5E5EA),
                    ),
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
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
