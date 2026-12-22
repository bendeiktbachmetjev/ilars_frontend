import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/apple_style.dart';
import '../../../widgets/fitted_text.dart';
import '../../../widgets/screen_headline.dart';

/// What the dashboard has to say about today.
enum TodayStatus { loggedOut, loading, failed, filled, nothingDue, due }

/// Top of the dashboard: today's date and the state of today's questionnaire.
/// The button that fills it in is at the bottom of the screen.
///
/// Pure presentation widget: all business logic (deciding on the [status],
/// editing today's answers) stays inside the dashboard state.
class TodayQuestionnaireCard extends StatelessWidget {
  const TodayQuestionnaireCard({
    super.key,
    required this.status,
    required this.errorMessage,
    required this.questionnaireName,
    required this.isOpening,
    required this.onEditToday,
  });

  final TodayStatus status;

  /// What went wrong, if [status] is failed.
  final String? errorMessage;

  /// The questionnaire that is due or filled.
  final String questionnaireName;

  /// Today's answers were tapped and are on their way.
  final bool isOpening;
  final VoidCallback onEditToday;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final String locale = Localizations.localeOf(context).toString();
    final String headline = switch (status) {
      TodayStatus.loggedOut || TodayStatus.loading => '',
      TodayStatus.failed => errorMessage!,
      TodayStatus.filled => l10n.allDoneToday,
      TodayStatus.nothingDue => l10n.allQuestionnairesUpToDate,
      TodayStatus.due => questionnaireName,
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
        if (status == TodayStatus.loading)
          // In the place of a one-line headline.
          Container(
            height: 32,
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.only(left: 4),
            child: const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          )
        else
          ScreenHeadline(
            headline,
            style: status == TodayStatus.failed
                ? AppleStyle.title
                : AppleStyle.headline,
          ),
        if (status == TodayStatus.filled) ...[
          const SizedBox(height: 18),
          _FilledToday(
            name: questionnaireName,
            isOpening: isOpening,
            onEdit: onEditToday,
          ),
        ],
      ],
    );
  }
}

/// Today's questionnaire with a check mark; a tap opens its answers again.
class _FilledToday extends StatelessWidget {
  const _FilledToday({
    required this.name,
    required this.isOpening,
    required this.onEdit,
  });

  final String name;
  final bool isOpening;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppleStyle.card,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isOpening ? null : onEdit,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            spacing: 14,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppleStyle.success.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: AppleStyle.successText,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    FittedText(name, style: AppleStyle.label),
                    Text(
                      AppLocalizations.of(context)!.editTodaysAnswers,
                      style: AppleStyle.label.copyWith(
                        fontSize: 15,
                        color: AppleStyle.accent,
                      ),
                    ),
                  ],
                ),
              ),
              if (isOpening)
                const SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                )
              else
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppleStyle.outline,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
