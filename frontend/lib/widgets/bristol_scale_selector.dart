import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_localizations.dart';
import '../theme/apple_style.dart';
import 'form/questionnaire_scaffold.dart';

/// The seven Bristol stool types as pictures: 1–6 in two columns, 7 below.
class BristolScaleSelector extends StatelessWidget {
  final int? selectedValue; // null = nothing chosen (allowed: the question is optional)
  final Function(int) onChanged;

  const BristolScaleSelector({
    super.key,
    required this.selectedValue,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FormHeading(AppLocalizations.of(context)!.stoolConsistency),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            for (final left in const [1, 3, 5])
              Row(
                spacing: 12,
                children: [
                  Expanded(child: _tile(left)),
                  Expanded(child: _tile(left + 1)),
                ],
              ),
            _tile(7),
          ],
        ),
      ],
    );
  }

  Widget _tile(int type) {
    final bool selected = type == selectedValue;
    return Semantics(
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onChanged(type);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 134,
          padding: const EdgeInsets.all(10),
          decoration: AppleStyle.cardDecoration(radius: 20).copyWith(
            border: Border.all(
              color: selected ? AppleStyle.accent : AppleStyle.card,
              width: 2.5,
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Padding(
                  // Clear of the number.
                  padding: const EdgeInsets.only(top: 16),
                  child: Image.asset(
                    'assets/images/bristol_scale/bristol_$type.png',
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const Icon(
                      Icons.image_rounded,
                      color: AppleStyle.outline,
                    ),
                  ),
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? AppleStyle.accent : AppleStyle.controlFill,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$type',
                  textScaler: TextScaler.noScaling,
                  style: AppleStyle.number.copyWith(
                    fontSize: 15,
                    color: selected ? Colors.white : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
