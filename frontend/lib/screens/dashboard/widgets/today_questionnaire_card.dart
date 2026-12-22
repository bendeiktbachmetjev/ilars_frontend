import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/apple_style.dart';
import '../../../widgets/screen_headline.dart';

/// What the dashboard has to say about today.
enum TodayStatus { loggedOut, loading, failed, filled, nothingDue, due }

/// Top of the dashboard: today's date and the name of today's questionnaire.
/// The button at the bottom of the screen says whether it is filled.
///
/// Pure presentation widget: all business logic (deciding on the [status])
/// stays inside the dashboard state.
class TodayQuestionnaireCard extends StatelessWidget {
  const TodayQuestionnaireCard({
    super.key,
    required this.status,
    required this.errorMessage,
    required this.questionnaireName,
  });

  final TodayStatus status;

  /// What went wrong, if [status] is failed. Still there while the next try is
  /// loading, so that the page under it does not jump.
  final String? errorMessage;

  /// The questionnaire that is due or filled.
  final String questionnaireName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final String locale = Localizations.localeOf(context).toString();
    final String headline = switch (status) {
      // Without words it is as high as one line of them.
      TodayStatus.loggedOut ||
      TodayStatus.loading ||
      TodayStatus.failed => errorMessage ?? '',
      TodayStatus.nothingDue => l10n.allQuestionnairesUpToDate,
      TodayStatus.due || TodayStatus.filled => questionnaireName,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            toBeginningOfSentenceCase(
              DateFormat.MMMMEEEEd(locale).format(DateTime.now()),
            ),
            style: AppleStyle.note.copyWith(fontSize: 15),
          ),
        ),
        const SizedBox(height: 2),
        // Another number of lines moves the page under them smoothly.
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          alignment: Alignment.topLeft,
          child: ScreenHeadline(
            headline,
            style:
                errorMessage == null ? AppleStyle.headline : AppleStyle.title,
          ),
        ),
      ],
    );
  }
}
