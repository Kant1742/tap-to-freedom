import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../application/game_controller.dart';
import '../../../application/game_sounds.dart';
import '../../../domain/career.dart';
import '../../../domain/upgrade.dart';
import 'details_dialog.dart';
import 'panel_row.dart';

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
    final counting = [
      for (final u in engine.config.upgrades)
        if (u.unlockRoleIndex == roleIndex) u.name,
    ];

    // What counts now comes first, what is finished goes last.
    int rank(UpgradeSpec u) {
      if (maxed.contains(u.id)) return 3;
      if (u.unlockRoleIndex == roleIndex) return 0;
      return u.unlockRoleIndex < roleIndex ? 1 : 2;
    }

    final upgrades = [
      for (var r = 0; r <= 3; r++)
        ...engine.config.upgrades.where((u) => rank(u) == r),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                next == null
                    ? 'Top of the ladder. Executive options raise your level.'
                    : 'Next role: ${next.name} in ${career.upgradesToNextRole} '
                          '${career.upgradesToNextRole == 1 ? 'upgrade' : 'upgrades'}',
                key: const Key('next-role'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
        if (next != null) ...[
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (career.level - 1) / career.role.levels!,
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: 'Only '),
                ..._list(counting),
                TextSpan(text: ' count toward ${next.name}.'),
              ],
            ),
            key: const Key('counting-options'),
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: Theme.of(context).colorScheme.outline),
          ),
        ],
        for (final upgrade in upgrades)
          _UpgradeRow(
            upgrade: upgrade,
            counts: upgrade.unlockRoleIndex == roleIndex,
            look:
                _looks[upgrade.id] ??
                (Icons.trending_up_rounded, AppTheme.gain),
          ),
      ],
    );
  }

  /// "A", "A and B" or "A, B and C", with the names in green.
  static List<TextSpan> _list(List<String> names) {
    if (names.isEmpty) return const [TextSpan(text: 'no options')];
    TextSpan name(String n) => TextSpan(
      text: n,
      style: const TextStyle(color: AppTheme.gain, fontWeight: FontWeight.w800),
    );
    return [
      for (var i = 0; i < names.length; i++) ...[
        if (i > 0) TextSpan(text: i == names.length - 1 ? ' and ' : ', '),
        name(names[i]),
      ],
    ];
  }
}

class _UpgradeRow extends ConsumerWidget {
  const _UpgradeRow({
    required this.upgrade,
    required this.look,
    required this.counts,
  });

  final UpgradeSpec upgrade;

  /// Whether buying this moves the player toward the next role.
  final bool counts;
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
    final role = careerLadder[upgrade.unlockRoleIndex].name;
    void details() => showDetails(context, (context, ref) {
      final s = ref.watch(gameControllerProvider);
      final open = engine.isUnlocked(s, upgrade);
      final current = careerLadder[engine.roleIndex(s)].name;
      return DetailsCard(
        icon: icon,
        color: color,
        title: upgrade.name,
        description: '${upgrade.description}.',
        facts: [
          ('Money per tap', '+${engine.upgradeRate(s, upgrade).format()}'),
          (
            'Owned',
            '${s.upgradeLevel(upgrade.id)}'
                '${upgrade.maxLevel == null ? '' : ' of ${upgrade.maxLevel}'}',
          ),
          if (!engine.isUpgradeMaxed(s, upgrade.id))
            ('Next one costs', engine.nextUpgradeCost(s, upgrade.id).format()),
          ('Opens at', role),
        ],
        note: !open
            ? 'Opens when you become $role.'
            : upgrade.unlockRoleIndex == engine.roleIndex(s)
            ? 'Counts toward your next promotion.'
            : 'Does not count toward promotion: only options that open at '
                  '$current do.',
        action: open && !engine.isUpgradeMaxed(s, upgrade.id)
            ? _BuyButton(upgrade: upgrade)
            : null,
      );
    });

    if (!unlocked) {
      return PanelRow(
        key: Key('locked-${upgrade.id}'),
        icon: Icons.lock_outline_rounded,
        color: color,
        dimmed: true,
        title: upgrade.name,
        subtitle: '+${rate.format()} per tap · unlocks at $role',
        trailing: LockBadge(role),
        onTap: details,
      );
    }

    return PanelRow(
      key: Key('upgrade-${upgrade.id}'),
      icon: icon,
      color: color,
      title: upgrade.name,
      titleColor: counts ? AppTheme.gain : null,
      subtitle:
          '+${rate.format()} per tap'
          '${level > 0 ? ' · owned $level${upgrade.maxLevel == null ? '' : '/${upgrade.maxLevel}'}' : ''}'
          '${counts ? '' : ' · no promotion'}',
      onTap: details,
      trailing: upgrade.maxLevel != null && level >= upgrade.maxLevel!
          ? const DoneBadge('Maxed')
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
