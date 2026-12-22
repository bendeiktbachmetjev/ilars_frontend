import 'package:flutter/material.dart';
import '../../../widgets/lars_line_chart.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/apple_style.dart';

/// "Statistics": section title + a card with the LARS/steps chart.
///
/// State is made public so [DashboardScreenState] can poke it via a
/// `GlobalKey<StatisticsSectionState>` to trigger a chart refresh after a
/// questionnaire is submitted or the patient code changes.
class StatisticsSection extends StatefulWidget {
  const StatisticsSection({super.key});

  @override
  State<StatisticsSection> createState() => StatisticsSectionState();
}

class StatisticsSectionState extends State<StatisticsSection> {
  final GlobalKey<LarsLineChartState> _chartKey =
      GlobalKey<LarsLineChartState>();

  Future<void> refresh() async {
    await _chartKey.currentState?.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
          child: Semantics(
            header: true,
            child: Text(
              AppLocalizations.of(context)!.statistics,
              style: AppleStyle.title,
            ),
          ),
        ),
        Container(
          decoration: AppleStyle.cardDecoration(),
          padding: const EdgeInsets.all(18),
          child: LarsLineChart(key: _chartKey),
        ),
      ],
    );
  }
}
