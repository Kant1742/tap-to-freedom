import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/game_controller.dart';
import '../../../domain/investment.dart';
import '../../../domain/venture.dart';
import 'investment_sheet.dart';
import 'panel_row.dart';
import 'venture_rows.dart';
import '../../../l10n/tr.dart';

/// Ways money earns money: investments that open as the player learns the
/// matching skill, in the order of the Skills tab, then the bank, which needs
/// none. Tapping a row opens its window with graphs and buttons.
/// Businesses and deals follow, and retiring once it is in sight.
class PassiveTab extends ConsumerWidget {
  const PassiveTab({this.section = 0, super.key});

  final int section;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final config = engine.config;
    final skillOrder = [for (final s in config.skills) s.id];
    int rank(InvestmentSpec spec) {
      final i = skillOrder.indexOf(spec.skillId);
      // The one named like its skill comes first, e.g. Stocks before
      // Dividend stocks.
      return (i < 0 ? skillOrder.length : i) * 2 +
          (spec.id == spec.skillId ? 0 : 1);
    }

    final investments = [...config.investments]
      ..sort((a, b) => rank(a).compareTo(rank(b)));
    final open = ref
        .watch(
          gameControllerProvider.select(
            (s) => [
              for (final i in investments)
                if (engine.isInvestmentOpen(s, i)) i.id,
            ].join(','),
          ),
        )
        .split(',')
        .where((id) => id.isNotEmpty);
    const business = [VentureSection(VentureGroup.business), DealSection()];
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
      children: [
        if (section == 0) ...[
          const RetireRow(),
          PanelCard(
            title: tr('Open to you'),
            children: [
              for (final spec in investments)
                if (open.contains(spec.id)) InvestmentRow(spec: spec),
              const BankRow(),
            ],
          ),
          if (open.length < investments.length)
            PanelCard(
              titleIcon: Icons.lock_rounded,
              title: tr('Learn the skill to open'),
              children: [
                for (final spec in investments)
                  if (!open.contains(spec.id)) InvestmentRow(spec: spec),
              ],
            ),
        ] else ...[
          ...business,
          const VentureSection(VentureGroup.business, owned: true),
        ],
      ],
    );
  }
}
