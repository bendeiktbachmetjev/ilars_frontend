import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../services/api_error.dart';
import '../../services/api_service.dart';

/// Sends a filled questionnaire and tells the patient how it went.
///
/// On success the form closes with `true`, so that the dashboard refreshes.
/// Otherwise it stays open with the answers in it. Returns whether the answers
/// were sent.
Future<bool> sendAnswers(
  BuildContext context,
  Future<void> Function(ApiService api, String patientCode) send,
) async {
  final l10n = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  final form = ModalRoute.of(context);
  final api = ApiService();
  String? problem;
  try {
    final code = await api.getPatientCode();
    if (code == null || code.isEmpty) {
      problem = l10n.pleaseSetPatientCode;
    } else {
      await send(api, code);
    }
  } catch (e) {
    problem = l10n.answersNotSent(apiErrorText(l10n, e));
  }
  messenger
    ..clearSnackBars() // an older "not sent" must not outlive a success
    ..showSnackBar(
      problem == null
          ? SnackBar(content: Text(l10n.submittedSuccessfully))
          : SnackBar(
              content: Text(problem),
              // Above the Submit button, so that it can be tapped again.
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 104),
            ),
    );
  // If the patient has left the form, popping would close the page under it.
  if (problem == null && (form?.isCurrent ?? false)) navigator.pop(true);
  return problem == null;
}
