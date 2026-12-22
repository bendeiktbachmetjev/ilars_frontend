import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/apple_style.dart';
import '../../widgets/form/answer_fields.dart';
import '../../widgets/form/questionnaire_scaffold.dart';

class Eq5d5lQuestionnaireScreen extends StatefulWidget {
  /// When non-null, the screen opens in "edit" mode and pre-fills its state
  /// from the map. Keys match the backend column names for eq5d5l_entries.
  final Map<String, dynamic>? initialData;

  const Eq5d5lQuestionnaireScreen({super.key, this.initialData});

  @override
  State<Eq5d5lQuestionnaireScreen> createState() => _Eq5d5lQuestionnaireScreenState();
}

class _Eq5d5lQuestionnaireScreenState extends State<Eq5d5lQuestionnaireScreen> {
  // null = not answered yet. Nothing is pre-selected, so an untouched
  // question can never be saved as a real answer.
  int? mobility;
  int? selfCare;
  int? usualActivities;
  int? painDiscomfort;
  int? anxietyDepression;
  int? healthVas; // VAS 0..100, set on the patient's first touch of the slider
  bool showMissing = false;

  @override
  void initState() {
    super.initState();
    final d = widget.initialData;
    if (d != null) {
      mobility = (d['mobility'] as num?)?.toInt();
      selfCare = (d['self_care'] as num?)?.toInt();
      usualActivities = (d['usual_activities'] as num?)?.toInt();
      painDiscomfort = (d['pain_discomfort'] as num?)?.toInt();
      anxietyDepression = (d['anxiety_depression'] as num?)?.toInt();
      healthVas = (d['health_vas'] as num?)?.toInt();
    }
  }

  Future<void> _submit() async {
    if (mobility == null ||
        selfCare == null ||
        usualActivities == null ||
        painDiscomfort == null ||
        anxietyDepression == null ||
        healthVas == null) {
      setState(() => showMissing = true);
      scrollToFirstMissing(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.answerAllQuestions)),
      );
      return;
    }
    final api = ApiService();
    final code = await api.getPatientCode();
    if (code == null || code.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.pleaseSetPatientCode)),
      );
      return;
    }

    try {
      final resp = await api.sendEq5d5l(
        patientCode: code,
        mobility: mobility!,
        selfCare: selfCare!,
        usualActivities: usualActivities!,
        painDiscomfort: painDiscomfort!,
        anxietyDepression: anxietyDepression!,
        healthVas: healthVas,
        rawData: {
          'mobility': mobility,
          'self_care': selfCare,
          'usual_activities': usualActivities,
          'pain_discomfort': painDiscomfort,
          'anxiety_depression': anxietyDepression,
          'health_vas': healthVas,
        },
      );
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.submittedSuccessfully)),
        );
        // Return true to indicate successful submission, so dashboard can refresh chart
        Navigator.of(context).pop(true);
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.submitFailed(resp.statusCode))),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.error(e.toString()))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    Widget question(
      String text,
      int? value,
      ValueChanged<int> onChanged,
      List<String> options,
    ) {
      return FormCard(
        children: [
          Question(
            label: text,
            missing: showMissing && value == null,
            answer: OptionList(
              options: options,
              value: value,
              onChanged: (v) => setState(() => onChanged(v)),
            ),
          ),
        ],
      );
    }

    return QuestionnaireScaffold(
      title: l10n.eq5d5lQuestionnaire,
      onSubmit: _submit,
      children: [
        question(l10n.mobility, mobility, (v) => mobility = v, [
          l10n.noProblemsWalking,
          l10n.slightProblemsWalking,
          l10n.moderateProblemsWalking,
          l10n.severeProblemsWalking,
          l10n.unableToWalk,
        ]),
        question(l10n.selfCare, selfCare, (v) => selfCare = v, [
          l10n.noProblemsWashing,
          l10n.slightProblemsWashing,
          l10n.moderateProblemsWashing,
          l10n.severeProblemsWashing,
          l10n.unableToWash,
        ]),
        question(
          l10n.usualActivitiesDescription,
          usualActivities,
          (v) => usualActivities = v,
          [
            l10n.noProblemsUsualActivities,
            l10n.slightProblemsUsualActivities,
            l10n.moderateProblemsUsualActivities,
            l10n.severeProblemsUsualActivities,
            l10n.unableToDoUsualActivities,
          ],
        ),
        question(
          l10n.painDiscomfort,
          painDiscomfort,
          (v) => painDiscomfort = v,
          [
            l10n.noPainDiscomfort,
            l10n.slightPainDiscomfort,
            l10n.moderatePainDiscomfort,
            l10n.severePainDiscomfort,
            l10n.extremePainDiscomfort,
          ],
        ),
        question(
          l10n.anxietyDepression,
          anxietyDepression,
          (v) => anxietyDepression = v,
          [
            l10n.notAnxiousDepressed,
            l10n.slightlyAnxiousDepressed,
            l10n.moderatelyAnxiousDepressed,
            l10n.severelyAnxiousDepressed,
            l10n.extremelyAnxiousDepressed,
          ],
        ),
        FormCard(
          children: [
            Question(
              label: '${l10n.healthTodayTitle}\n${l10n.healthTodayDescription}',
              missing: showMissing && healthVas == null,
              answer: _HealthScale(
                value: healthVas,
                onChanged: (v) => setState(() => healthVas = v),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The upright 0–100 scale with its numbers, and the chosen one large.
class _HealthScale extends StatelessWidget {
  const _HealthScale({required this.value, required this.onChanged});

  final int? value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    // Merged, so that a screen reader says what the slider is for.
    return MergeSemantics(
      child: SizedBox(
        height: 260,
        child: Row(
          children: [
            // Twice as wide as the slider needs, and all of it can be touched.
            SizedBox(
              width: 96,
              child: Stack(
                children: [
                  _marks(),
                  RotatedBox(
                    quarterTurns: -1,
                    child: AnswerSlider(
                      value: value,
                      max: 100,
                      onChanged: onChanged,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    AppLocalizations.of(context)!.yourHealthTodayIs,
                    textAlign: TextAlign.center,
                    style: AppleStyle.note,
                  ),
                  Flexible(
                    child: ExcludeSemantics(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          value?.toString() ?? '—',
                          style: AppleStyle.headline.copyWith(
                            fontSize: 56,
                            color:
                                value == null ? AppleStyle.secondaryText : null,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The numbers left of the slider, each level with its place on the track.
  Widget _marks() {
    const double height = 18;
    return Positioned(
      left: 0,
      width: 30,
      top: AnswerSlider.thumbRadius - height / 2,
      bottom: AnswerSlider.thumbRadius - height / 2,
      child: ExcludeSemantics(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final mark in const [100, 75, 50, 25, 0])
              SizedBox(
                height: height,
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    '$mark',
                    textScaler: TextScaler.noScaling,
                    style: AppleStyle.note.copyWith(height: 1),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
