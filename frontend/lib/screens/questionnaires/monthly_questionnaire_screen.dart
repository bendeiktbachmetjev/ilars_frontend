import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/form/answer_fields.dart';
import '../../widgets/form/questionnaire_scaffold.dart';

class MonthlyQuestionnaireScreen extends StatefulWidget {
  /// When non-null, the screen opens in "edit" mode and pre-fills its state
  /// from the map. Keys match the backend column names for monthly_entries.
  final Map<String, dynamic>? initialData;

  const MonthlyQuestionnaireScreen({super.key, this.initialData});

  @override
  State<MonthlyQuestionnaireScreen> createState() => _MonthlyQuestionnaireScreenState();
}

class _MonthlyQuestionnaireScreenState extends State<MonthlyQuestionnaireScreen> {
  // null = not answered yet. Nothing is pre-selected, so an untouched
  // question can never be saved as a real answer.
  int? avoidTravel;
  int? avoidSocial;
  int? embarrassed;
  int? worryNotice;
  int? depressed;
  int? control;
  int? satisfaction;
  bool showMissing = false;

  @override
  void initState() {
    super.initState();
    final d = widget.initialData;
    if (d != null) {
      avoidTravel = (d['avoid_travel'] as num?)?.toInt();
      avoidSocial = (d['avoid_social'] as num?)?.toInt();
      embarrassed = (d['embarrassed'] as num?)?.toInt();
      worryNotice = (d['worry_notice'] as num?)?.toInt();
      depressed = (d['depressed'] as num?)?.toInt();
      control = (d['control'] as num?)?.toInt();
      satisfaction = (d['satisfaction'] as num?)?.toInt();
    }
  }

  Future<void> _submit() async {
    if (avoidTravel == null ||
        avoidSocial == null ||
        embarrassed == null ||
        worryNotice == null ||
        depressed == null ||
        control == null ||
        satisfaction == null) {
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

    final overall = ((control! + satisfaction!) / 2).round();
    final raw = {
      'avoid_travel': avoidTravel,
      'avoid_social': avoidSocial,
      'embarrassed': embarrassed,
      'worry_notice': worryNotice,
      'depressed': depressed,
      'control': control,
      'satisfaction': satisfaction,
    };

    try {
      final resp = await api.sendMonthly(
        patientCode: code,
        qolScore: overall,
        rawData: raw,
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

    /// A statement rated from 1 (not at all) to 4 (very much).
    Widget rating(String text, int? value, ValueChanged<int> onChanged) {
      return FormCard(
        children: [
          Question(
            label: text,
            missing: showMissing && value == null,
            answer: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                ChoiceButtons(
                  options: const [(1, '1'), (2, '2'), (3, '3'), (4, '4')],
                  value: value,
                  onChanged: (v) => setState(() => onChanged(v)),
                  expand: true,
                ),
                ScaleEnds(low: l10n.scaleNotAtAll, high: l10n.scaleVeryMuch),
              ],
            ),
          ),
        ],
      );
    }

    return QuestionnaireScaffold(
      title: l10n.monthlyQualityOfLife,
      onSubmit: _submit,
      children: [
        rating(l10n.avoidTraveling, avoidTravel, (v) => avoidTravel = v),
        rating(l10n.avoidSocialActivities, avoidSocial, (v) => avoidSocial = v),
        rating(l10n.feelEmbarrassed, embarrassed, (v) => embarrassed = v),
        rating(l10n.worryOthersNotice, worryNotice, (v) => worryNotice = v),
        rating(l10n.feelDepressed, depressed, (v) => depressed = v),
        FormCard(
          children: [
            SliderQuestion(
              label: l10n.feelInControl,
              missing: showMissing && control == null,
              value: control,
              max: 10,
              lowEnd: l10n.scaleNotAtAll,
              highEnd: l10n.scaleCompletely,
              onChanged: (v) => setState(() => control = v),
            ),
          ],
        ),
        FormCard(
          children: [
            SliderQuestion(
              label: l10n.overallSatisfaction,
              missing: showMissing && satisfaction == null,
              value: satisfaction,
              max: 10,
              lowEnd: l10n.scaleVeryDissatisfied,
              highEnd: l10n.scaleVerySatisfied,
              onChanged: (v) => setState(() => satisfaction = v),
            ),
          ],
        ),
      ],
    );
  }
}
