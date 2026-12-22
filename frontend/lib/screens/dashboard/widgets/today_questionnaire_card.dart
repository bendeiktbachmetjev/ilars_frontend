import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/apple_style.dart';
import '../../../widgets/fitted_text.dart';
import '../../../widgets/screen_headline.dart';
import 'pill_button.dart';

/// Top of the dashboard: today's date, the state of today's questionnaire
/// and its primary CTA.
///
/// Pure presentation widget: all business logic (deciding which branch to
/// show, opening a questionnaire, editing today's answers) stays inside the
/// dashboard state. This widget only maps already-computed state into the
/// corresponding UI.
class TodayQuestionnaireCard extends StatelessWidget {
  const TodayQuestionnaireCard({
    super.key,
    required this.isLoading,
    required this.isOpening,
    required this.errorMessage,
    required this.nextQuestionnaireType,
    required this.isTodayFilled,
    required this.todayFilledType,
    required this.nextQuestionnaireName,
    required this.todayFilledQuestionnaireName,
    required this.onFillNow,
    required this.onEditToday,
    required this.onRetry,
  });

  final bool isLoading;

  /// Today's answers were tapped and are on their way.
  final bool isOpening;
  final String? errorMessage;
  final String? nextQuestionnaireType;
  final bool isTodayFilled;
  final String? todayFilledType;
  final String nextQuestionnaireName;
  final String todayFilledQuestionnaireName;
  final VoidCallback onFillNow;
  final VoidCallback onEditToday;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final String locale = Localizations.localeOf(context).toString();

    final String headline;
    Widget? action;

    if (isLoading) {
      headline = '';
    } else if (errorMessage != null) {
      headline = errorMessage!;
      action = PillButton(
        label: l10n.retry,
        icon: Icons.refresh_rounded,
        onPressed: onRetry,
        style: PillButtonStyle.primary,
      );
    } else if (todayFilledType != null) {
      // Completed today + edit affordance.
      headline = l10n.allDoneToday;
      action = _FilledToday(
        name: todayFilledQuestionnaireName,
        isOpening: isOpening,
        onEdit: onEditToday,
      );
    } else if (nextQuestionnaireType == null || isTodayFilled) {
      // Nothing due, or is_today_filled=true without a type from the server.
      headline = l10n.allQuestionnairesUpToDate;
    } else {
      headline = nextQuestionnaireName;
      action = PillButton(
        label: l10n.fillItNow,
        onPressed: onFillNow,
        style: PillButtonStyle.primary,
      );
    }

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
        if (isLoading)
          // As tall as a one-line headline with its button.
          const SizedBox(
            height: 110,
            child: Center(child: CircularProgressIndicator()),
          )
        else
          ScreenHeadline(
            headline,
            style:
                errorMessage == null ? AppleStyle.headline : AppleStyle.title,
          ),
        if (action != null) ...[const SizedBox(height: 18), action],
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
