import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../../services/diary.dart';
import '../../../theme/apple_style.dart';
import '../../../widgets/fitted_text.dart';

/// One day of the diary: what the patient answered, in the words of the
/// questionnaires, what they ate and drank, and their steps. Answers that say
/// "no" or "none" are left out.
class DayCard extends StatelessWidget {
  const DayCard({
    super.key,
    required this.data,
    required this.day,
    required this.onPrevious,
    required this.onNext,
  });

  final DiaryData data;
  final DateTime day;

  /// Null at the edge of the period.
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final answers = data.daily[day];
    final said = answers == null ? const <String>[] : _answers(l10n, answers);
    final lars = data.lars[day];
    final steps = data.steps[day];
    String date(DateFormat format) =>
        toBeginningOfSentenceCase(format.format(day));
    final lines = [
      if (answers != null) ...[
        (l10n.food, _had(answers, _foods(l10n))),
        (l10n.drinks, _had(answers, _drinks(l10n))),
      ],
      if (steps != null)
        (
          l10n.steps,
          NumberFormat.decimalPattern(l10n.localeName).format(steps),
        ),
    ];
    final done = [
      if (answers != null && said.isEmpty) l10n.dailyQuestionnaire,
      if (lars == null && data.weekly.contains(day)) l10n.weeklyQuestionnaire,
      if (data.monthly.contains(day)) l10n.monthlyQuestionnaire,
      if (data.eq5d5l.contains(day)) l10n.qualityOfLifeQuestionnaire,
    ];
    return Container(
      decoration: AppleStyle.cardDecoration(),
      // Room for the answers of a usual day, so that the arrows stay under the
      // finger when a day with fewer of them comes.
      constraints: const BoxConstraints(minHeight: 220),
      // The icons of the arrows end where the text does.
      padding: const EdgeInsets.fromLTRB(18, 14, 6, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                // One node with both lines, which is read out when they change.
                child: MergeSemantics(
                  child: Semantics(
                    header: true,
                    liveRegion: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedText(
                          date(DateFormat.EEEE(l10n.localeName)),
                          style: AppleStyle.note,
                        ),
                        FittedText(
                          date(DateFormat.MMMMd(l10n.localeName)),
                          style: AppleStyle.title,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              _arrow(Icons.chevron_left_rounded, l10n.previousDay, onPrevious),
              _arrow(Icons.chevron_right_rounded, l10n.nextDay, onNext),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 12, right: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                if (data.isFilled(day))
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final answer in said) _Chip(answer),
                      if (lars != null) _Chip('LARS: $lars'),
                      for (final name in done) _Chip(name, done: true),
                    ],
                  )
                else
                  Text(l10n.noAnswers, style: AppleStyle.detail),
                for (final (name, text) in lines)
                  if (text.isNotEmpty)
                    _Line(
                      name: name,
                      allNames: [l10n.food, l10n.drinks, l10n.steps],
                      text: text,
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget _arrow(IconData icon, String name, VoidCallback? onPressed) =>
      IconButton(
        icon: Icon(icon, size: 28),
        color: AppleStyle.accent,
        disabledColor: AppleStyle.track,
        tooltip: name,
        onPressed: onPressed,
      );

  /// The answers of a daily questionnaire, except food and drinks.
  static List<String> _answers(AppLocalizations l10n, DailyAnswers answers) {
    String ofTen(String name, String column) =>
        '$name: ${answers[column]} ${l10n.outOf(10)}';
    bool some(String column) => (answers[column] as num? ?? 0) > 0;
    return [
      if (answers['stool_count'] case final count?) '${l10n.stool}: $count',
      if (answers['night_stools'] == 'Yes') l10n.nightStools,
      if (answers['urgency'] == 'Yes') l10n.urgentNeed,
      if (answers['leakage'] == 'Liquid')
        '${l10n.stoolLeakage}: ${l10n.liquid.toLowerCase()}',
      if (answers['leakage'] == 'Solid')
        '${l10n.stoolLeakage}: ${l10n.solid.toLowerCase()}',
      if (answers['incomplete_evacuation'] == 'Yes') l10n.incompleteEvacuation,
      if (some('pads_used')) '${l10n.padsUsed}: ${answers['pads_used']}',
      if (some('bloating')) ofTen(l10n.bloating, 'bloating'),
      if (some('impact_score')) ofTen(l10n.impactOnLife, 'impact_score'),
      if (some('activity_interfere'))
        ofTen(l10n.activityInterference, 'activity_interfere'),
      if (answers['bristol_scale'] case final type?)
        '${l10n.stoolConsistency}: $type',
    ];
  }

  /// "legumes, berries 2": which of [items] there was, and how much of it if
  /// more than one. Without the "(any)" that some names have in the form.
  static String _had(DailyAnswers answers, Map<String, String> items) => [
    for (final MapEntry(key: column, value: name) in items.entries)
      if (answers[column] case final num amount when amount > 0)
        // The number stays on the line of its word.
        name.toLowerCase().split(' (').first +
            (amount > 1 ? '\u00A0$amount' : ''),
  ].join(', ');

  static Map<String, String> _foods(AppLocalizations l10n) => {
    'food_vegetables_all': l10n.foodVegetablesAllTypes,
    'food_root_vegetables': l10n.foodRootVegetables,
    'food_whole_grains': l10n.foodWholeGrains,
    'food_whole_grain_bread': l10n.foodWholeGrainBread,
    'food_nuts_and_seeds': l10n.foodNutsAndSeeds,
    'food_legumes': l10n.foodLegumes,
    'food_fruits_with_skin': l10n.foodFruitsWithSkin,
    'food_berries': l10n.foodBerriesAny,
    'food_soft_fruits_no_skin': l10n.foodSoftFruitsWithoutSkin,
    'food_muesli_and_bran': l10n.foodMuesliAndBranCereals,
  };

  static Map<String, String> _drinks(AppLocalizations l10n) => {
    'drink_water': l10n.drinkWater,
    'drink_coffee': l10n.drinkCoffee,
    'drink_tea': l10n.drinkTea,
    'drink_alcohol': l10n.drinkAlcohol,
    'drink_carbonated': l10n.drinkCarbonatedDrinks,
    'drink_juices': l10n.drinkJuices,
    'drink_dairy': l10n.drinkDairyDrinks,
    'drink_energy': l10n.drinkEnergyDrinks,
  };
}

/// One answer. [done] is for a questionnaire whose answers are not shown: only
/// that it is filled in.
class _Chip extends StatelessWidget {
  const _Chip(this.text, {this.done = false});

  final String text;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: AppleStyle.cardDecoration(
        color: done ? AppleStyle.successWash : AppleStyle.accentWash,
        radius: 10,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          if (done)
            const Icon(
              Icons.check_rounded,
              size: 18,
              color: AppleStyle.successText,
            ),
          Flexible(
            child: FittedText(
              text,
              style: AppleStyle.note.copyWith(
                color: done ? AppleStyle.successText : AppleStyle.primaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A name and what belongs to it, beside it or, where the names take too much
/// of the width, below it.
class _Line extends StatelessWidget {
  const _Line({required this.name, required this.allNames, required this.text});

  final String name;

  /// The names of all lines of the card: their texts start at one edge.
  final List<String> allNames;
  final String text;

  @override
  Widget build(BuildContext context) {
    final nameWidth = textWidth(context, allNames, AppleStyle.detail) + 1;
    final nameText = Text(name, style: AppleStyle.detail);
    final content = FittedText(text, style: AppleStyle.body);
    return MergeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) =>
            nameWidth > constraints.maxWidth * 0.36
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [nameText, content],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 14,
                children: [
                  SizedBox(width: nameWidth, child: nameText),
                  Expanded(child: content),
                ],
              ),
      ),
    );
  }
}
