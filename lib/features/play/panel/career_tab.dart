import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../application/game_controller.dart';
import '../../../application/game_sounds.dart';
import '../../../domain/career.dart';
import '../../../domain/upgrade.dart';
import 'details_dialog.dart';
import 'panel_row.dart';
import '../../../l10n/tr.dart';

/// Upgrades that raise the money earned per tap, each with its own price.
class CareerTab extends ConsumerWidget {
  const CareerTab({super.key});

  static const Map<String, (IconData, Color)> _looks = {
    'microjob': (Icons.handyman_rounded, Color(0xFF14B8A6)),
    'course': (Icons.school_rounded, Color(0xFF22C55E)),
    'certificate': (Icons.workspace_premium_rounded, Color(0xFFA855F7)),
    'networking': (Icons.groups_rounded, Color(0xFFF97316)),
    'mentor': (Icons.psychology_rounded, Color(0xFF0EA5E9)),
    'mba': (Icons.business_center_rounded, Color(0xFF6366F1)),
    'conference': (Icons.mic_rounded, Color(0xFFEC4899)),
    'leadership': (Icons.military_tech_rounded, Color(0xFFEAB308)),
    'consulting': (Icons.support_agent_rounded, Color(0xFF06B6D4)),
    'book': (Icons.menu_book_rounded, Color(0xFF8B5CF6)),
    'clients': (Icons.handshake_rounded, Color(0xFF10B981)),
    'board': (Icons.event_seat_rounded, Color(0xFFF43F5E)),
    'fundraising': (Icons.savings_rounded, Color(0xFF84CC16)),
    'deals': (Icons.gavel_rounded, Color(0xFF3B82F6)),
    'sideproject': (Icons.construction_rounded, Color(0xFFF97316)),
    'patent': (Icons.lightbulb_rounded, Color(0xFFEAB308)),
    'brand': (Icons.campaign_rounded, Color(0xFFEC4899)),
    'advisors': (Icons.psychology_rounded, Color(0xFF14B8A6)),
    'vision': (Icons.rocket_launch_rounded, Color(0xFFF43F5E)),
    'expansion': (Icons.public_rounded, Color(0xFF0EA5E9)),
    'acquisitions': (Icons.domain_add_rounded, Color(0xFFD946EF)),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final career = ref.watch(
      gameControllerProvider.select((s) => engine.career(s)),
    );
    final roleIndex = roleIndexOf(career.role.name);
    // As text, so the list is only rebuilt when it changes.
    final maxed = ref
        .watch(
          gameControllerProvider.select(
            (s) => [
              for (final u in engine.config.upgrades)
                if (engine.isUpgradeMaxed(s, u.id)) u.id,
            ].join(','),
          ),
        )
        .split(',');
    final next = career.nextRole;
    Widget row(UpgradeSpec u) => _UpgradeRow(
      upgrade: u,
      look: _looks[u.id] ?? (Icons.trending_up_rounded, AppTheme.gain),
    );
    final all = engine.config.upgrades;
    final wanted = [
      for (final u in all)
        if (!maxed.contains(u.id)) u,
    ];
    final counting = wanted.where((u) => u.unlockRoleIndex == roleIndex);
    final extra = wanted.where((u) => u.unlockRoleIndex < roleIndex);
    final finished = all.where((u) => maxed.contains(u.id));
    final levels = career.role.levels;

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
      children: [
        PanelCard(
          key: const Key('next-role'),
          title: next == null
              ? tr('Each one raises your level')
              : tr('Next role: {next}', {'next': tr(next.name)}),
          note: next == null
              ? null
              : tr('{count} of {all} upgrades', {
                  'count': career.level - 1,
                  'all': levels!,
                }),
          progress: next == null ? null : (career.level - 1) / levels!,
          children: [for (final u in counting) row(u)],
        ),
        if (extra.isNotEmpty)
          PanelCard(
            title: tr('More pay, no promotion'),
            children: [for (final u in extra) row(u)],
          ),
        for (var r = roleIndex + 1; r < careerLadder.length; r++)
          if (wanted.any((u) => u.unlockRoleIndex == r))
            PanelCard(
              titleIcon: Icons.lock_rounded,
              title: tr('Opens at {role}', {'role': tr(careerLadder[r].name)}),
              children: [
                for (final u in wanted)
                  if (u.unlockRoleIndex == r) row(u),
              ],
            ),
        if (finished.isNotEmpty)
          PanelCard(
            title: tr('Finished'),
            note: '${finished.length}',
            children: [for (final u in finished) row(u)],
          ),
      ],
    );
  }
}

class _UpgradeRow extends ConsumerWidget {
  const _UpgradeRow({required this.upgrade, required this.look});

  final UpgradeSpec upgrade;

  final (IconData, Color) look;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    // Rebuild only when this row's level, price or affordability changes.
    final (level, affordable, unlocked, price, rate) = ref.watch(
      gameControllerProvider.select(
        (s) => (
          s.upgradeLevel(upgrade.id),
          engine.canBuyUpgrade(s, upgrade.id),
          engine.isUnlocked(s, upgrade),
          engine.nextUpgradeCost(s, upgrade.id),
          engine.upgradeRate(s, upgrade),
        ),
      ),
    );
    final (icon, color) = look;
    final role = tr(careerLadder[upgrade.unlockRoleIndex].name);
    void details() => showDetails(context, (context, ref) {
      final s = ref.watch(gameControllerProvider);
      final open = engine.isUnlocked(s, upgrade);
      final current = tr(careerLadder[engine.roleIndex(s)].name);
      return DetailsCard(
        icon: icon,
        color: color,
        title: tr(upgrade.name),
        description: '${tr(upgrade.description)}.',
        facts: [
          (tr('Money per tap'), '+${engine.upgradeRate(s, upgrade).format()}'),
          (
            tr('Owned'),
            '${s.upgradeLevel(upgrade.id)}'
                '${upgrade.maxLevel == null ? '' : tr(' of {maxLevel}', {'maxLevel': upgrade.maxLevel!})}',
          ),
          if (!engine.isUpgradeMaxed(s, upgrade.id))
            (
              tr('Next one costs'),
              engine.nextUpgradeCost(s, upgrade.id).format(),
            ),
          (tr('Opens at'), role),
        ],
        note: !open
            ? tr('Opens when you become {role}.', {'role': role})
            : upgrade.unlockRoleIndex == engine.roleIndex(s)
            ? tr('Counts toward your next promotion.')
            : tr(
                'Does not count toward promotion: only options that open at '
                '{current} do.',
                {'current': current},
              ),
        action: open && !engine.isUpgradeMaxed(s, upgrade.id)
            ? _BuyButton(upgrade: upgrade)
            : null,
      );
    });

    if (!unlocked) {
      return PanelRow(
        key: Key('locked-${upgrade.id}'),
        icon: icon,
        color: color,
        dimmed: true,
        title: tr(upgrade.name),
        subtitle: tr('+{rate} per tap', {'rate': rate.format()}),
        onTap: details,
      );
    }

    return PanelRow(
      key: Key('upgrade-${upgrade.id}'),
      icon: icon,
      color: color,
      title: tr(upgrade.name),
      titleNote: upgrade.maxLevel != null
          ? '$level/${upgrade.maxLevel}'
          : level > 0
          ? '$level'
          : null,
      subtitle: tr('+{rate} per tap', {'rate': rate.format()}),
      onTap: details,
      trailing: upgrade.maxLevel != null && level >= upgrade.maxLevel!
          ? DoneBadge(tr('Maxed'))
          : PriceButton.price(
              key: Key('buy-${upgrade.id}'),
              price: price,
              onPressed: affordable
                  ? () {
                      ref
                          .read(gameControllerProvider.notifier)
                          .buyUpgrade(upgrade.id);
                      ref.read(gameSoundsProvider).purchase();
                    }
                  : null,
            ),
    );
  }
}

/// The Buy button of an upgrade's details window.
class _BuyButton extends ConsumerWidget {
  const _BuyButton({required this.upgrade});

  final UpgradeSpec upgrade;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final (price, affordable) = ref.watch(
      gameControllerProvider.select(
        (s) => (
          engine.nextUpgradeCost(s, upgrade.id),
          engine.canBuyUpgrade(s, upgrade.id),
        ),
      ),
    );
    return PriceButton.price(
      key: const Key('details-buy'),
      price: price,
      onPressed: affordable
          ? () {
              ref.read(gameControllerProvider.notifier).buyUpgrade(upgrade.id);
              ref.read(gameSoundsProvider).purchase();
            }
          : null,
    );
  }
}
