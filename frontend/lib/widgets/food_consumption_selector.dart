import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import 'form/consumption_list.dart';

/// What the patient ate today.
class FoodConsumptionSelector extends StatelessWidget {
  final Map<String, int> selectedItems;
  final void Function(Map<String, int>) onChanged;

  const FoodConsumptionSelector({
    super.key,
    required this.selectedItems,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ConsumptionList(
      title: l10n.whatDidYouConsumeToday,
      selectedItems: selectedItems,
      onChanged: onChanged,
      items: [
        (
          key: 'vegetables_all_types',
          emoji: '🥬',
          name: l10n.foodVegetablesAllTypes,
          examples: l10n.foodVegetablesExamples,
          unit: l10n.unitServings,
        ),
        (
          key: 'root_vegetables',
          emoji: '🍠',
          name: l10n.foodRootVegetables,
          examples: l10n.foodRootVegetablesExamples,
          unit: l10n.unitServings,
        ),
        (
          key: 'whole_grains',
          emoji: '🍞',
          name: l10n.foodWholeGrains,
          examples: l10n.foodWholeGrainsExamples,
          unit: l10n.unitServings,
        ),
        (
          key: 'whole_grain_bread',
          emoji: '🍞',
          name: l10n.foodWholeGrainBread,
          examples: l10n.foodWholeGrainBreadExamples,
          unit: l10n.unitSlices,
        ),
        (
          key: 'nuts_and_seeds',
          emoji: '🌰',
          name: l10n.foodNutsAndSeeds,
          examples: l10n.foodNutsAndSeedsExamples,
          unit: l10n.unitHandfuls,
        ),
        (
          key: 'legumes',
          emoji: '🌱',
          name: l10n.foodLegumes,
          examples: l10n.foodLegumesExamples,
          unit: l10n.unitServings,
        ),
        (
          key: 'fruits_with_skin',
          emoji: '🍏',
          name: l10n.foodFruitsWithSkin,
          examples: l10n.foodFruitsWithSkinExamples,
          unit: l10n.unitPieces,
        ),
        (
          key: 'berries_any',
          emoji: '🍓',
          name: l10n.foodBerriesAny,
          examples: l10n.foodBerriesExamples,
          unit: l10n.unitHandfuls,
        ),
        (
          key: 'soft_fruits_without_skin',
          emoji: '🍌',
          name: l10n.foodSoftFruitsWithoutSkin,
          examples: l10n.foodSoftFruitsExamples,
          unit: l10n.unitPieces,
        ),
        (
          key: 'muesli_and_bran_cereals',
          emoji: '🥣',
          name: l10n.foodMuesliAndBranCereals,
          examples: l10n.foodMuesliExamples,
          unit: l10n.unitServings,
        ),
      ],
    );
  }
}
