import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/game_controller.dart';
import '../../../domain/career.dart';
import 'game_panel.dart';
import 'panel_row.dart';
import '../../../l10n/tr.dart';

/// The Money or Skills tab: its content once the player's career is far
/// enough, and until then what opens it and how far away that is.
class LockedUntilLevel extends ConsumerWidget {
  const LockedUntilLevel({required this.tab, this.section = 0, super.key});

  final PanelTab tab;
  final int section;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final (open, toGo) = ref.watch(
      gameControllerProvider.select(
        (s) => (engine.moneyTabsOpen(s), engine.upgradesToMoneyTabs(s)),
      ),
    );
    if (open) return tab.build(section);
    final level = CareerPosition(
      role: careerLadder[engine.config.moneyTabsRole],
      level: engine.config.moneyTabsLevel,
      nextRole: null,
      upgradesToNextRole: null,
    ).title;
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
      children: [
        PanelRow(
          key: const Key('tab-locked'),
          icon: Icons.lock_rounded,
          color: Theme.of(context).colorScheme.primary,
          title: tr('Opens at {level}', {'level': level}),
          subtitle: tr('{count} more career {count|upgrade|upgrades}', {
            'count': toGo,
          }),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            tab == PanelTab.skills
                ? tr(
                    'Here you will learn to invest, spend less and earn more '
                    'per tap.',
                  )
                : tr(
                    'Here your money will earn money: the bank, investments '
                    'and later your own businesses.',
                  ),
          ),
        ),
      ],
    );
  }
}
