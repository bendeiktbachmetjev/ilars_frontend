import 'package:flutter/material.dart';

import '../../theme/apple_style.dart';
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

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FormHeading(title),
        FormCard(
          children: [
            for (final item in items)
              LayoutBuilder(
                builder: (context, constraints) =>
                    _row(item, _namesFit(context, constraints.maxWidth)),
              ),
          ],
        ),
      ],
    );
  }

  /// Whether every name fits beside its counter without breaking a word.
  bool _namesFit(BuildContext context, double rowWidth) {
    final double room =
        rowWidth - _emojiWidth - 2 * _gap - CounterField.width;
    return items.every((item) {
      final name = TextPainter(
        text: TextSpan(
          text: item.name,
          style: DefaultTextStyle.of(context).style.merge(AppleStyle.label),
        ),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final bool fits = name.minIntrinsicWidth <= room;
      name.dispose();
      return fits;
    });
  }

  static const double _emojiWidth = 34;
  static const double _gap = 10;

  Widget _row(ConsumptionItem item, bool nameBesideCounter) {
    final name = Text(item.name, style: AppleStyle.label);
    final unit = Text(item.unit, style: AppleStyle.note);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: _gap,
      children: [
        SizedBox(
          width: _emojiWidth,
          child: Text(
            item.emoji,
            textScaler: TextScaler.noScaling,
            style: const TextStyle(fontSize: 26, height: 1.6),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              if (!nameBesideCounter) name,
              Row(
                spacing: _gap,
                children: [
                  Expanded(
                    child: nameBesideCounter
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [name, unit],
                          )
                        : unit,
                  ),
                  CounterField(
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
                  ),
                ],
              ),
              Text(item.examples, style: AppleStyle.note),
            ],
          ),
        ),
      ],
    );
  }
}
