import 'package:flutter/material.dart';

import '../../theme/apple_style.dart';
import '../fitted_text.dart';
import 'answer_fields.dart';
import 'questionnaire_scaffold.dart';

/// Something the patient counts: a food or a drink. The [key] is what is
/// saved, so it is the same in every language.
typedef ConsumptionItem = ({
  String key,
  String emoji,
  String name,
  String examples,
  String unit,
});

/// Foods or drinks, each with a counter for how much of it there was today.
class ConsumptionList extends StatelessWidget {
  const ConsumptionList({
    super.key,
    required this.title,
    required this.items,
    required this.selectedItems,
    required this.onChanged,
  });

  final String title;
  final List<ConsumptionItem> items;

  /// Amount by [ConsumptionItem.key]; what was not had is left out.
  final Map<String, int> selectedItems;
  final void Function(Map<String, int>) onChanged;

  static const double _emojiWidth = 34;
  static const double _gap = 8;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FormHeading(title),
        LayoutBuilder(
          builder: (context, constraints) {
            final double room = constraints.maxWidth -
                2 * FormCard.inset -
                _emojiWidth -
                2 * _gap -
                CounterField.width;
            final double longestWord = textWidth(
              context,
              [for (final item in items) item.name],
              AppleStyle.label,
              longestWord: true,
            );
            return FormCard(
              children: [
                for (final item in items)
                  _row(item, nameBesideCounter: longestWord <= room),
              ],
            );
          },
        ),
      ],
    );
  }

  /// All rows of a list look alike: with the name beside the counter or, where
  /// one of the names has too long a word for that, above it.
  Widget _row(ConsumptionItem item, {required bool nameBesideCounter}) {
    // The counter reads out the name and the unit.
    final name = ExcludeSemantics(
      child: FittedText(item.name, style: AppleStyle.label),
    );
    final unit = ExcludeSemantics(
      child: Text(item.unit, style: AppleStyle.note),
    );
    final examples = Text(item.examples, style: AppleStyle.note);
    final counter = CounterField(
      label: '${item.name}, ${item.unit}',
      value: selectedItems[item.key] ?? 0,
      max: 10,
      hideZero: true,
      onChanged: (quantity) {
        final newSelection = Map<String, int>.from(selectedItems);
        if (quantity == 0) {
          newSelection.remove(item.key);
        } else {
          newSelection[item.key] = quantity;
        }
        onChanged(newSelection);
      },
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: _gap,
      children: [
        ExcludeSemantics(
          child: SizedBox(
            width: _emojiWidth,
            child: Text(
              item.emoji,
              textScaler: TextScaler.noScaling,
              style: const TextStyle(fontSize: 26, height: 1.6),
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: nameBesideCounter
                ? [
                    Row(
                      spacing: _gap,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [name, unit],
                          ),
                        ),
                        counter,
                      ],
                    ),
                    examples,
                  ]
                : [
                    name,
                    examples,
                    Row(
                      spacing: _gap,
                      children: [
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: unit,
                          ),
                        ),
                        counter,
                      ],
                    ),
                  ],
          ),
        ),
      ],
    );
  }
}
