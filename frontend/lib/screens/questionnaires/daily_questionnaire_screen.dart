import 'package:flutter/material.dart';
import '../../widgets/bristol_scale_selector.dart';
import '../../services/api_service.dart';
import '../../widgets/food_consumption_selector.dart';
import '../../widgets/drink_consumption_selector.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/form/answer_fields.dart';
import '../../widgets/form/questionnaire_scaffold.dart';

class DailyQuestionnaireScreen extends StatefulWidget {
  /// When non-null, the screen opens in "edit" mode and pre-fills its state
  /// from the map. Keys match the backend column names for daily_entries.
  final Map<String, dynamic>? initialData;

  const DailyQuestionnaireScreen({super.key, this.initialData});

  @override
  State<DailyQuestionnaireScreen> createState() => _DailyQuestionnaireScreenState();
}

class _DailyQuestionnaireScreenState extends State<DailyQuestionnaireScreen> {
  // Counters start at 0: the patient sees the number, and 0 is a real answer.
  int stoolCount = 0;
  int padsUsed = 0;
  // null = not answered yet. Nothing is pre-selected, so an untouched
  // question can never be saved as a real answer.
  String? urgency;
  String? nightStools;
  String? leakage;
  String? incompleteEvac;
  int? bloating;
  int? impactScore;
  int? activityInterfere;
  int? bristolScale; // optional: stays null (saved as empty) if skipped
  bool showMissing = false;
  
  // Variables for food and drink consumption
  Map<String, int> consumedFoodItems = {};
  Map<String, int> consumedDrinkItems = {};

  @override
  void initState() {
    super.initState();
    final d = widget.initialData;
    if (d == null) return;

    stoolCount = (d['stool_count'] as num?)?.toInt() ?? stoolCount;
    padsUsed = (d['pads_used'] as num?)?.toInt() ?? padsUsed;
    urgency = d['urgency'] as String?;
    nightStools = d['night_stools'] as String?;
    leakage = d['leakage'] as String?;
    incompleteEvac = d['incomplete_evacuation'] as String?;
    bloating = (d['bloating'] as num?)?.toInt();
    impactScore = (d['impact_score'] as num?)?.toInt();
    activityInterfere = (d['activity_interfere'] as num?)?.toInt();
    bristolScale = (d['bristol_scale'] as num?)?.toInt();

    // Food keys on the UI side correspond to the selector's own keys; we map
    // db columns back to those keys here (same names used when saving).
    const foodMap = <String, String>{
      'food_vegetables_all': 'vegetables_all_types',
      'food_root_vegetables': 'root_vegetables',
      'food_whole_grains': 'whole_grains',
      'food_whole_grain_bread': 'whole_grain_bread',
      'food_nuts_and_seeds': 'nuts_and_seeds',
      'food_legumes': 'legumes',
      'food_fruits_with_skin': 'fruits_with_skin',
      'food_berries': 'berries_any',
      'food_soft_fruits_no_skin': 'soft_fruits_without_skin',
      'food_muesli_and_bran': 'muesli_and_bran_cereals',
    };
    const drinkMap = <String, String>{
      'drink_water': 'water',
      'drink_coffee': 'coffee',
      'drink_tea': 'tea',
      'drink_alcohol': 'alcohol',
      'drink_carbonated': 'carbonated_drinks',
      'drink_juices': 'juices',
      'drink_dairy': 'dairy_drinks',
      'drink_energy': 'energy_drinks',
    };
    final foods = <String, int>{};
    foodMap.forEach((col, uiKey) {
      final v = d[col];
      if (v is num && v.toInt() > 0) foods[uiKey] = v.toInt();
    });
    if (foods.isNotEmpty) consumedFoodItems = foods;

    final drinks = <String, int>{};
    drinkMap.forEach((col, uiKey) {
      final v = d[col];
      if (v is num && v.toInt() > 0) drinks[uiKey] = v.toInt();
    });
    if (drinks.isNotEmpty) consumedDrinkItems = drinks;
  }

  Future<void> _submit() async {
    if (urgency == null ||
        nightStools == null ||
        leakage == null ||
        incompleteEvac == null ||
        bloating == null ||
        impactScore == null ||
        activityInterfere == null) {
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

    final raw = {
      'stool_count': stoolCount,
      'pads_used': padsUsed,
      'urgency': urgency,
      'night_stools': nightStools,
      'leakage': leakage,
      'incomplete_evacuation': incompleteEvac,
      'bloating': bloating,
      'impact_score': impactScore,
      'activity_interfere': activityInterfere,
    };

    try {
      final resp = await api.sendDaily(
        patientCode: code,
        bristolScale: bristolScale,
        foodConsumption: consumedFoodItems,
        drinkConsumption: consumedDrinkItems,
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
    final yesNo = [('Yes', l10n.yes), ('No', l10n.no)];
    bool missing(Object? answer) => showMissing && answer == null;

    return QuestionnaireScaffold(
      title: l10n.dailySymptoms,
      note: l10n.dailyWarning,
      onSubmit: _submit,
      children: [
        FormCard(
          children: [
            FormRow(
              label: l10n.stoolPerDay,
              answer: CounterField(
                label: l10n.stoolPerDay,
                value: stoolCount,
                onChanged: (v) => setState(() => stoolCount = v),
              ),
            ),
            FormRow(
              label: l10n.padsUsed,
              answer: CounterField(
                label: l10n.padsUsed,
                value: padsUsed,
                onChanged: (v) => setState(() => padsUsed = v),
              ),
            ),
          ],
        ),
        FormCard(
          children: [
            FormRow(
              label: l10n.urgent,
              missing: missing(urgency),
              answer: ChoiceButtons(
                options: yesNo,
                value: urgency,
                onChanged: (v) => setState(() => urgency = v),
              ),
            ),
            FormRow(
              label: l10n.nightStools,
              missing: missing(nightStools),
              answer: ChoiceButtons(
                options: yesNo,
                value: nightStools,
                onChanged: (v) => setState(() => nightStools = v),
              ),
            ),
            Question(
              label: l10n.stoolLeakage,
              missing: missing(leakage),
              answer: ChoiceButtons(
                options: [
                  ('None', l10n.none),
                  ('Liquid', l10n.liquid),
                  ('Solid', l10n.solid),
                ],
                value: leakage,
                onChanged: (v) => setState(() => leakage = v),
                expand: true,
              ),
            ),
            FormRow(
              label: l10n.incompleteEvacuation,
              missing: missing(incompleteEvac),
              answer: ChoiceButtons(
                options: yesNo,
                value: incompleteEvac,
                onChanged: (v) => setState(() => incompleteEvac = v),
              ),
            ),
          ],
        ),
        FormCard(
          children: [
            SliderQuestion(
              label: l10n.bloating,
              missing: missing(bloating),
              value: bloating,
              max: 10,
              lowEnd: l10n.scaleNone,
              highEnd: l10n.scaleVeryStrong,
              onChanged: (v) => setState(() => bloating = v),
            ),
            SliderQuestion(
              label: l10n.impactOnLife,
              missing: missing(impactScore),
              value: impactScore,
              max: 10,
              lowEnd: l10n.scaleNone,
              highEnd: l10n.scaleVeryStrong,
              onChanged: (v) => setState(() => impactScore = v),
            ),
            SliderQuestion(
              label: l10n.activityInterference,
              missing: missing(activityInterfere),
              value: activityInterfere,
              max: 10,
              lowEnd: l10n.scaleNone,
              highEnd: l10n.scaleVeryStrong,
              onChanged: (v) => setState(() => activityInterfere = v),
            ),
          ],
        ),
        DrinkConsumptionSelector(
          selectedItems: consumedDrinkItems,
          onChanged: (items) => setState(() => consumedDrinkItems = items),
        ),
        FoodConsumptionSelector(
          selectedItems: consumedFoodItems,
          onChanged: (items) => setState(() => consumedFoodItems = items),
        ),
        BristolScaleSelector(
          selectedValue: bristolScale,
          onChanged: (v) => setState(() => bristolScale = v),
        ),
      ],
    );
  }
}
