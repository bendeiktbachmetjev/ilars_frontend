import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/apple_style.dart';
import '../../widgets/form/answer_fields.dart';
import '../../widgets/form/questionnaire_scaffold.dart';

class WeeklyQuestionnaireScreen extends StatefulWidget {
  /// When non-null, the screen opens in "edit" mode and pre-fills its state
  /// from the map. Keys match the backend column names for weekly_entries.
  final Map<String, dynamic>? initialData;

  const WeeklyQuestionnaireScreen({super.key, this.initialData});

  @override
  State<WeeklyQuestionnaireScreen> createState() => _WeeklyQuestionnaireScreenState();
}

class _WeeklyQuestionnaireScreenState extends State<WeeklyQuestionnaireScreen> {
  // null = not answered yet. Nothing is pre-selected, so an untouched
  // question can never be saved as a real answer.
  int? flatusControl;
  int? liquidStoolLeakage;
  int? bowelFrequency;
  int? repeatBowelOpening;
  int? urgencyToToilet;
  bool showMissing = false;

  @override
  void initState() {
    super.initState();
    final d = widget.initialData;
    if (d != null) {
      flatusControl = (d['flatus_control'] as num?)?.toInt();
      liquidStoolLeakage = (d['liquid_stool_leakage'] as num?)?.toInt();
      bowelFrequency = (d['bowel_frequency'] as num?)?.toInt();
      repeatBowelOpening = (d['repeat_bowel_opening'] as num?)?.toInt();
      urgencyToToilet = (d['urgency_to_toilet'] as num?)?.toInt();
    }
  }

  /// Returns null until all five questions are answered.
  int? _calculateTotalScore() {
    if (flatusControl == null ||
        liquidStoolLeakage == null ||
        bowelFrequency == null ||
        repeatBowelOpening == null ||
        urgencyToToilet == null) {
      return null;
    }
    // LARS scoring system based on the standard questionnaire
    final scores = [
      [0, 4, 7], // flatusControl: No never, Yes less than once per week, Yes at least once per week
      [0, 3, 3], // liquidStoolLeakage: No never, Yes less than once per week, Yes at least once per week
      [4, 2, 0, 5], // bowelFrequency: >7/day, 4-7/day, 1-3/day, <1/day
      [0, 9, 11], // repeatBowelOpening: No never, Yes less than once per week, Yes at least once per week
      [0, 11, 16], // urgencyToToilet: No never, Yes less than once per week, Yes at least once per week
    ];
    
    return scores[0][flatusControl!] + 
           scores[1][liquidStoolLeakage!] + 
           scores[2][bowelFrequency!] + 
           scores[3][repeatBowelOpening!] + 
           scores[4][urgencyToToilet!];
  }

  Future<void> _submit() async {
    final totalScore = _calculateTotalScore();
    if (totalScore == null) {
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
      final resp = await api.sendWeekly(
        patientCode: code,
        flatusControl: flatusControl!,
        liquidStoolLeakage: liquidStoolLeakage!,
        bowelFrequency: bowelFrequency!,
        repeatBowelOpening: repeatBowelOpening!,
        urgencyToToilet: urgencyToToilet!,
        rawData: {"total_score": totalScore},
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
    final totalScore = _calculateTotalScore();
    final howOften = [
      l10n.noNever,
      l10n.yesLessThanOncePerWeek,
      l10n.yesAtLeastOncePerWeek,
    ];

    Widget question(
      String text,
      int? value,
      ValueChanged<int> onChanged, {
      List<String>? options,
    }) {
      return FormCard(
        children: [
          Question(
            label: text,
            missing: showMissing && value == null,
            answer: OptionList(
              options: options ?? howOften,
              value: value,
              onChanged: (v) => setState(() => onChanged(v)),
            ),
          ),
        ],
      );
    }

    return QuestionnaireScaffold(
      title: l10n.larsScoreQuestionnaire,
      note: l10n.weeklyWarning,
      onSubmit: _submit,
      children: [
        question(
          l10n.flatusControlQuestion,
          flatusControl,
          (v) => flatusControl = v,
        ),
        question(
          l10n.liquidStoolLeakageQuestion,
          liquidStoolLeakage,
          (v) => liquidStoolLeakage = v,
        ),
        question(
          l10n.bowelFrequencyQuestion,
          bowelFrequency,
          (v) => bowelFrequency = v,
          options: [
            l10n.moreThan7TimesPerDay,
            l10n.timesPerDay('4', '7'),
            l10n.timesPerDay('1', '3'),
            l10n.lessThanOncePerDay,
          ],
        ),
        question(
          l10n.repeatBowelOpeningQuestion,
          repeatBowelOpening,
          (v) => repeatBowelOpening = v,
        ),
        question(
          l10n.urgencyToToiletQuestion,
          urgencyToToilet,
          (v) => urgencyToToilet = v,
        ),
        FormCard(
          children: [
            FormRow(
              label: l10n.totalScore,
              answer: Text(
                totalScore?.toString() ?? '—',
                style: AppleStyle.number.copyWith(
                  fontSize: 30,
                  color: totalScore == null
                      ? AppleStyle.secondaryText
                      : totalScore <= 20
                          ? AppleStyle.successText
                          : totalScore <= 29
                              ? AppleStyle.warningText
                              : AppleStyle.destructiveText,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
