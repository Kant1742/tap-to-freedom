import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/game_controller.dart';
import '../../../domain/investment.dart';
import '../../../domain/story_rules.dart';
import '../../../domain/venture.dart';
import 'investment_sheet.dart';
import 'venture_rows.dart';

/// Ways money earns money: investments that open as the player learns the
/// matching skill, in the order of the Skills tab, then the bank, open from
/// the start. Tapping a row opens its window with graphs and buttons.
/// Businesses and deals follow, and retiring once it is in sight.
class PassiveTab extends ConsumerWidget {
  const PassiveTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(gameEngineProvider).config;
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
    // Businesses lead once the first one can be bought.
    final engine = ref.watch(gameEngineProvider);
    final started = ref.watch(
      gameControllerProvider.select(
        (s) => config.ventures.any(
          (v) =>
              v.group == VentureGroup.business &&
              engine.isVentureUnlocked(s, v),
        ),
      ),
    );
    const business = [VentureSection(VentureGroup.business), DealSection()];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      children: [
        const RetireRow(),
        if (started) ...business,
        for (final spec in investments) InvestmentRow(spec: spec),
        const BankRow(),
        if (!started) ...business,
        const VentureSection(VentureGroup.business, owned: true),
      ],
    );
  }
}
