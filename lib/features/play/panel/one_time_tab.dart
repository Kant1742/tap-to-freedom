import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../application/game_controller.dart';
import '../../../application/game_sounds.dart';
import '../../../domain/game_config.dart';
import '../../../domain/game_state.dart';
import '../../../domain/one_time_item.dart';
import '../../../domain/venture.dart';
import 'details_dialog.dart';
import 'news.dart';
import 'panel_row.dart';
import 'venture_rows.dart';
import '../../../l10n/tr.dart';

/// Work beyond the daily job: a gig now and then, projects with a
/// deadline, the team, and tools bought once.
class JobsTab extends StatelessWidget {
  const JobsTab({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
    children: [
      PanelCard(title: tr('Weekend gig'), children: [const _GigRow()]),
      const ProjectSection(),
    ],
  );
}

class TeamToolsTab extends ConsumerWidget {
  const TeamToolsTab({super.key});

  /// How each tool looks, here and in the office.
  static const Map<String, (IconData, Color)> looks = {
    'chair': (Icons.chair_rounded, Color(0xFF8B5CF6)),
    'laptop': (Icons.laptop_mac_rounded, Color(0xFF0EA5E9)),
    'headphones': (Icons.headphones_rounded, Color(0xFFEC4899)),
    'internet': (Icons.wifi_rounded, Color(0xFF22C55E)),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final owned = ref.watch(gameControllerProvider.select((s) => s.items));
    Widget row(OneTimeItemSpec item) => _ItemRow(
      item: item,
      look: looks[item.id] ?? (Icons.star_rounded, Colors.amber),
    );
    final wanted = engine.config.items.where((i) => !owned.contains(i.id));
    final bought = engine.config.items.where((i) => owned.contains(i.id));
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
      children: [
        if (wanted.isNotEmpty)
          PanelCard(
            title: tr('Tools to buy'),
            children: [for (final item in wanted) row(item)],
          ),
        const VentureSection(VentureGroup.team),
        const VentureSection(VentureGroup.team, owned: true),
        if (bought.isNotEmpty)
          PanelCard(
            title: tr('Your tools'),
            note: '${bought.length}',
            children: [for (final item in bought) row(item)],
          ),
      ],
    );
  }
}

class _GigRow extends ConsumerWidget {
  const _GigRow();

  /// Each new offer comes at least [stepDays] after the last, so it has
  /// another name.
  static String _gigName(GameState s, int cooldownDays, int stepDays) {
    final last = s.lastGigMinute;
    final offer = last == null
        ? 0
        : (last ~/ GameConfig.minutesPerDay + cooldownDays) ~/ stepDays;
    return tr(gigNames[offer % gigNames.length]);
  }

  static const Color _orange = Color(0xFFF97316);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    // Days left changes once a day; pay changes with the tap rate.
    final (minutesLeft, pay, taps, name) = ref.watch(
      gameControllerProvider.select(
        (s) => (
          engine.minutesUntilGig(s),
          engine.gigPay(s),
          engine.tapsWorth(s, engine.gigPay(s)),
          _gigName(s, engine.config.gigCooldownDays, engine.config.gigSkipDays),
        ),
      ),
    );
    final daysLeft =
        (minutesLeft + GameConfig.minutesPerDay - 1) ~/
        GameConfig.minutesPerDay;
    final days = engine.config.gigCooldownDays;
    final controller = ref.read(gameControllerProvider.notifier);
    final ready = minutesLeft == 0;

    final row = PanelRow(
      key: const Key('gig'),
      icon: Icons.emoji_people_rounded,
      color: _orange,
      title: ready ? name : tr('Weekend gig'),
      subtitle: ready
          ? tr('+{pay}, as much as {taps} taps', {
              'pay': pay.formatCompact(),
              'taps': taps,
            })
          : tr('Next gig in {days} {days|day|days}', {'days': daysLeft}),
      effects: ready
          ? [
              (
                icon: Icons.monetization_on_rounded,
                color: AppTheme.gain,
                text: tr('+{pay} · {taps}x', {
                  'pay': pay.formatCompact(),
                  'taps': taps,
                }),
              ),
            ]
          : null,
      onTap: () => showDetails(context, (context, ref) {
        final s = ref.watch(gameControllerProvider);
        return DetailsCard(
          icon: Icons.emoji_people_rounded,
          color: _orange,
          title: tr('Weekend gig'),
          description: tr(
            'Extra work on the side. The next offer comes {days} days after '
            'you do one, or {skipDays} days after you skip one. Each '
            'offer pays as much as {gigMinMultiplier} to {gigMaxMultiplier} '
            'taps, with a minimum for beginners; big ones are rare.',
            {
              'days': days,
              'skipDays': engine.config.gigSkipDays,
              'gigMinMultiplier': engine.config.gigMinMultiplier,
              'gigMaxMultiplier': engine.config.gigMaxMultiplier,
            },
          ),
          facts: [
            if (engine.canDoGig(s))
              (
                tr('This offer'),
                tr('{pay} · {taps}x', {
                  'pay': engine.gigPay(s).format(),
                  'taps': engine.tapsWorth(s, engine.gigPay(s)),
                }),
              ),
            (tr('Smallest gig now'), engine.gigPayRange(s).$1.format()),
            (tr('Biggest gig now'), engine.gigPayRange(s).$2.format()),
            (tr('Gigs done'), '${s.stats.gigs}'),
          ],
          note: tr('The Negotiation skill raises gig pay.'),
        );
      }),
      trailing: ready
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  key: const Key('skip-gig'),
                  // Narrow, so the offer's name has room.
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(48, 40),
                  ),
                  onPressed: controller.skipGig,
                  child: Text(tr('{gig|Skip|Skip}', {'gig': true})),
                ),
                PriceButton(
                  key: const Key('do-gig'),
                  icon: Icons.bolt_rounded,
                  label: tr('Do it'),
                  onPressed: controller.doGig,
                ),
              ],
            )
          : PriceButton(
              key: const Key('do-gig'),
              icon: Icons.bolt_rounded,
              label: tr('{days}d', {'days': daysLeft}),
              onPressed: null,
            ),
    );
    return Spotlight(
      color: ref.watch(spotlightProvider) == News.gig
          ? News.gig.colors.first
          : null,
      child: ready
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [row, const _GigRange()],
            )
          : row,
    );
  }
}

/// Where this offer stands between the smallest and the biggest gig, so the
/// player can choose to take it or skip it.
class _GigRange extends ConsumerWidget {
  const _GigRange();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final (better, least, leastTaps, most, mostTaps) = ref.watch(
      gameControllerProvider.select((s) {
        final (least, most) = engine.gigPayRange(s);
        return (
          engine.gigBetterThanPercent(s),
          least,
          engine.tapsWorth(s, least),
          most,
          engine.tapsWorth(s, most),
        );
      }),
    );
    final outline = Theme.of(context).colorScheme.outline;
    final color = better >= 67
        ? AppTheme.gain
        : better >= 34
        ? const Color(0xFFD97706)
        : AppTheme.loss;
    final ends = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: outline,
    );
    return Padding(
      key: const Key('gig-range'),
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              // A little is always filled, so the bar never looks broken.
              value: (better / 100).clamp(0.03, 1),
              minHeight: 7,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(
                tr('{pay} · {taps}x', {
                  'pay': least.formatCompact(),
                  'taps': leastTaps,
                }),
                style: ends,
              ),
              Expanded(
                child: Text(
                  better == 0
                      ? tr('Smallest offer')
                      : tr('Beats {better}% of gigs', {'better': better}),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: color,
                  ),
                ),
              ),
              Text(
                tr('{pay} · {taps}x', {
                  'pay': most.formatCompact(),
                  'taps': mostTaps,
                }),
                style: ends,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ItemRow extends ConsumerWidget {
  const _ItemRow({required this.item, required this.look});

  final OneTimeItemSpec item;
  final (IconData, Color) look;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final (owned, affordable, cost) = ref.watch(
      gameControllerProvider.select(
        (s) => (
          s.items.contains(item.id),
          engine.canBuyItem(s, item.id),
          engine.itemCost(s, item.id),
        ),
      ),
    );
    final (icon, color) = look;

    return PanelRow(
      icon: icon,
      color: color,
      title: tr(item.name),
      subtitle: tr('+{percent}% per tap', {'percent': item.tapBonusPercent}),
      onTap: () => showDetails(context, (context, ref) {
        final s = ref.watch(gameControllerProvider);
        final has = s.items.contains(item.id);
        return DetailsCard(
          icon: icon,
          color: color,
          title: tr(item.name),
          description: tr(item.description),
          facts: [
            (tr('Tap income'), '+${item.tapBonusPercent}%'),
            if (!has) (tr('Price now'), engine.itemCost(s, item.id).format()),
          ],
          note: has
              ? tr('You own it.')
              : tr(
                  'Bought once, kept forever. Each item you buy makes the '
                  'others cost {times} times as much.',
                  {'times': engine.config.itemPriceGrowthPercent ~/ 100},
                ),
          action: has ? null : _BuyItemButton(item: item),
        );
      }),
      trailing: owned
          ? DoneBadge(tr('Owned'))
          : PriceButton.price(
              key: Key('buy-item-${item.id}'),
              price: cost,
              onPressed: affordable
                  ? () {
                      ref
                          .read(gameControllerProvider.notifier)
                          .buyItem(item.id);
                      ref.read(gameSoundsProvider).purchase();
                    }
                  : null,
            ),
    );
  }
}

/// The Buy button of an item's details window.
class _BuyItemButton extends ConsumerWidget {
  const _BuyItemButton({required this.item});

  final OneTimeItemSpec item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final (price, affordable) = ref.watch(
      gameControllerProvider.select(
        (s) => (engine.itemCost(s, item.id), engine.canBuyItem(s, item.id)),
      ),
    );
    return PriceButton.price(
      key: const Key('details-buy'),
      price: price,
      onPressed: affordable
          ? () {
              ref.read(gameControllerProvider.notifier).buyItem(item.id);
              ref.read(gameSoundsProvider).purchase();
            }
          : null,
    );
  }
}
