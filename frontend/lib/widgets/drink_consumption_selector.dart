import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import 'form/consumption_list.dart';

/// What the patient drank today.
class DrinkConsumptionSelector extends StatelessWidget {
  final Map<String, int> selectedItems;
  final void Function(Map<String, int>) onChanged;

  const DrinkConsumptionSelector({
    super.key,
    required this.selectedItems,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ConsumptionList(
      title: l10n.whatDidYouDrinkToday,
      selectedItems: selectedItems,
      onChanged: onChanged,
      items: [
        (
          key: 'water',
          emoji: '💧',
          name: l10n.drinkWater,
          examples: l10n.drinkWaterExamples,
          unit: l10n.unitGlasses,
        ),
        (
          key: 'coffee',
          emoji: '☕',
          name: l10n.drinkCoffee,
          examples: l10n.drinkCoffeeExamples,
          unit: l10n.unitCups,
        ),
        (
          key: 'tea',
          emoji: '🫖',
          name: l10n.drinkTea,
          examples: l10n.drinkTeaExamples,
          unit: l10n.unitCups,
        ),
        (
          key: 'alcohol',
          emoji: '🍷',
          name: l10n.drinkAlcohol,
          examples: l10n.drinkAlcoholExamples,
          unit: l10n.unitDrinks,
        ),
        (
          key: 'carbonated_drinks',
          emoji: '🥤',
          name: l10n.drinkCarbonatedDrinks,
          examples: l10n.drinkCarbonatedExamples,
          unit: l10n.unitCans,
        ),
        (
          key: 'juices',
          emoji: '🧃',
          name: l10n.drinkJuices,
          examples: l10n.drinkJuicesExamples,
          unit: l10n.unitGlasses,
        ),
        (
          key: 'dairy_drinks',
          emoji: '🥛',
          name: l10n.drinkDairyDrinks,
          examples: l10n.drinkDairyExamples,
          unit: l10n.unitGlasses,
        ),
        (
          key: 'energy_drinks',
          emoji: '⚡',
          name: l10n.drinkEnergyDrinks,
          examples: l10n.drinkEnergyExamples,
          unit: l10n.unitCans,
        ),
      ],
    );
  }
}
