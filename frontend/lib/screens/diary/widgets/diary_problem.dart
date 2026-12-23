import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../services/api_error.dart';
import '../../../services/diary.dart';
import '../../../theme/apple_style.dart';
import '../../dashboard/widgets/pill_button.dart';

/// Why the diary could not be loaded, with a button to try again.
class DiaryProblem extends StatelessWidget {
  const DiaryProblem(this.diary, {super.key});

  final Diary diary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      decoration: AppleStyle.cardDecoration(),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Text(apiErrorText(l10n, diary.problem!), style: AppleStyle.detail),
          PillButton(
            label: l10n.retry,
            onPressed: diary.refresh,
            style: PillButtonStyle.secondary,
            busy: diary.loading,
          ),
        ],
      ),
    );
  }
}
