import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/close_window.dart';
import '../../../app/theme.dart';
import '../../../application/game_controller.dart';
import '../../../application/game_sounds.dart';
import '../../../domain/career.dart';
import '../../../domain/game_config.dart';
import '../../../domain/game_engine.dart';
import '../../../domain/game_state.dart';
import '../../../domain/story_rules.dart';
import '../../../domain/venture.dart';
import '../welcome.dart';
import '../widgets/life_bars.dart';
import 'details_dialog.dart';
import 'panel_row.dart';
import '../../../l10n/tr.dart';

const Map<String, IconData> _icons = {
  'assistant': Icons.support_agent_rounded,
  'specialist': Icons.school_rounded,
  'manager': Icons.event_available_rounded,
  'sales_lead': Icons.campaign_rounded,
  'director': Icons.badge_rounded,
  'successor': Icons.workspace_premium_rounded,
  'vending': Icons.fastfood_rounded,
  'food_truck': Icons.local_shipping_rounded,
  'car_wash': Icons.local_car_wash_rounded,
  'laundromat': Icons.local_laundry_service_rounded,
  'coffee_shop': Icons.local_cafe_rounded,
  'gym': Icons.fitness_center_rounded,
  'storage': Icons.warehouse_rounded,
  'building': Icons.domain_rounded,
  'hotel': Icons.hotel_rounded,
  'studio': Icons.movie_rounded,
  'mall': Icons.local_mall_rounded,
  'airline': Icons.flight_rounded,
  'network': Icons.live_tv_rounded,
  'car_brand': Icons.electric_car_rounded,
  'chips': Icons.memory_rounded,
  'moon': Icons.nightlight_rounded,
  'rental': Icons.key_rounded,
  'course_site': Icons.ondemand_video_rounded,
  'company': Icons.storefront_rounded,
  'product': Icons.widgets_rounded,
  'city': Icons.location_city_rounded,
  'franchise': Icons.hub_rounded,
  'factory': Icons.factory_rounded,
  'fund': Icons.account_balance_rounded,
  'vineyard': Icons.wine_bar_rounded,
  'global': Icons.public_rounded,
  'rival': Icons.sports_kabaddi_rounded,
  'tower': Icons.apartment_rounded,
  'bank': Icons.savings_rounded,
  'space': Icons.rocket_launch_rounded,
  'bike': Icons.pedal_bike_rounded,
  'guitar': Icons.music_note_rounded,
  'car': Icons.directions_car_rounded,
  'garden': Icons.yard_rounded,
  'cabin': Icons.cabin_rounded,
  'boat': Icons.sailing_rounded,
  'villa': Icons.villa_rounded,
  'charity': Icons.volunteer_activism_rounded,
  'club': Icons.sports_soccer_rounded,
  'museum': Icons.museum_rounded,
  'island': Icons.beach_access_rounded,
  'orbit': Icons.satellite_alt_rounded,
};

const Map<VentureGroup, Color> _colors = {
  VentureGroup.team: Color(0xFF0EA5E9),
  VentureGroup.business: Color(0xFFF97316),
  VentureGroup.dream: Color(0xFFEC4899),
};

/// The ventures of one group under their heading: what can be bought now
/// and the next locked one, or with [owned] what the player has. The rest
/// stays a surprise.
class VentureSection extends ConsumerWidget {
  const VentureSection(this.group, {this.owned = false, super.key});

  final VentureGroup group;
  final bool owned;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final (mine, role) = ref.watch(
      gameControllerProvider.select(
        (s) => (s.story.ventures, engine.roleIndex(s)),
      ),
    );
    bool open(VentureSpec v) =>
        role >= v.unlockRoleIndex &&
        (v.requires == null || mine.contains(v.requires));
    final all = engine.config.ventures.where((v) => v.group == group);
    final game = ref.read(gameControllerProvider);
    // Read again when hard times begin or end, or something is bought.
    ref.watch(gameControllerProvider.select((s) => s.story.flags));
    // What hard times took away is not on the list.
    final wanted = all.where(
      (v) => !mine.contains(v.id) && !engine.isVentureBlocked(game, v),
    );
    final locked = wanted.where((v) => !open(v)).firstOrNull;
    final rows = [
      if (owned)
        ...all.where((v) => mine.contains(v.id))
      else ...[
        ...wanted.where(open),
        ?locked,
      ],
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return PanelCard(
      title: owned ? tr(group.title) : tr(group.offer),
      note: owned ? '${rows.length}' : null,
      children: [
        for (final v in rows) VentureRow(venture: v, key: ValueKey(v.id)),
      ],
    );
  }
}

/// What [v] does, such as "+$24.00 a day".
String _effect(GameEngine engine, GameState s, VentureSpec v) =>
    switch (v.group) {
      VentureGroup.team => tr('+{amount} a day', {
        'amount': engine.teamIncome(s, v.tapsPer100Days).format(),
      }),
      VentureGroup.business => tr('+{amount} a day', {
        'amount': engine.businessIncome(s, v).format(),
      }),
      VentureGroup.dream => tr('{change} happiness a month', {
        'change': signedPerMonth(v.happinessPerDay),
      }),
    };

class VentureRow extends ConsumerWidget {
  const VentureRow({required this.venture, super.key});

  final VentureSpec venture;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = venture;
    final engine = ref.watch(gameEngineProvider);
    final (owned, open, affordable, price, effect) = ref.watch(
      gameControllerProvider.select(
        (s) => (
          s.story.ventures.contains(v.id),
          engine.isVentureUnlocked(s, v),
          engine.canBuyVenture(s, v.id),
          engine.venturePrice(s, v.id),
          _effect(engine, s, v),
        ),
      ),
    );
    final icon = _icons[v.id] ?? Icons.star_rounded;
    final color = _colors[v.group]!;
    // The business it grows from comes first, then the rank.
    final needsFirst =
        v.requires != null &&
        !ref.watch(
          gameControllerProvider.select(
            (s) => s.story.ventures.contains(v.requires),
          ),
        );
    final waitsFor = needsFirst
        ? tr(engine.ventureById(v.requires!).name)
        : tr(careerLadder[v.unlockRoleIndex].name);

    void buy() {
      ref.read(gameControllerProvider.notifier).buyVenture(v.id);
      ref.read(gameSoundsProvider).purchase();
    }

    return PanelRow(
      key: Key('venture-${v.id}'),
      icon: icon,
      color: color,
      dimmed: !owned && !open,
      title: tr(v.name),
      subtitle: effect,
      effects: v.group == VentureGroup.dream
          ? [
              (
                icon: Icons.sentiment_satisfied_rounded,
                color: happinessColor,
                text: tr('{change} a month', {
                  'change': signedPerMonth(v.happinessPerDay),
                }),
              ),
            ]
          : null,
      trailing: owned
          ? DoneBadge(v.group == VentureGroup.team ? tr('Hired') : tr('Yours'))
          : !open
          ? LockBadge(
              needsFirst
                  ? tr('Later')
                  : tr(careerLadder[v.unlockRoleIndex].name),
            )
          : PriceButton.price(
              key: Key('buy-${v.id}'),
              price: price,
              onPressed: affordable ? buy : null,
            ),
      onTap: () => showDetails(context, (context, ref) {
        final s = ref.watch(gameControllerProvider);
        final has = s.story.ventures.contains(v.id);
        final canOpen = engine.isVentureUnlocked(s, v);
        final first = engine.soldBefore(s, v.id);
        final sellable = has && v.group == VentureGroup.business;
        return DetailsCard(
          icon: icon,
          color: color,
          title: tr(v.name),
          flavor: tr(v.description),
          description: switch (v.group) {
            VentureGroup.team => tr(
              'Earns every day without using your energy, and more as you '
              'earn more per tap. Stops when you have not worked for {days} '
              'days.',
              {'days': engine.config.teamAloneDays},
            ),
            VentureGroup.business => tr(
              'Brings money every day, whether you work or not. The price '
              'and the income follow inflation.',
            ),
            VentureGroup.dream => tr(
              'Makes every day of your life a bit better.',
            ),
          },
          facts: [
            (tr('Effect'), _effect(engine, s, v)),
            if (!has) (tr('Price now'), engine.venturePrice(s, v.id).format()),
            if (sellable)
              (tr('Sells for'), engine.ventureResale(s, v.id).format()),
          ],
          note: !has && !canOpen
              ? tr('Opens with: {name}.', {'name': waitsFor})
              : !has && s.story.soldToRival == v.id
              ? tr('Your rival owns it now and asks for much more.')
              : sellable && first != null
              ? tr('Sell "{name}" first.', {'name': tr(first.name)})
              : null,
          action: has
              ? sellable
                    ? OutlinedButton(
                        key: const Key('sell-venture'),
                        onPressed: engine.canSellVenture(s, v.id)
                            ? () {
                                ref
                                    .read(gameControllerProvider.notifier)
                                    .sellVenture(v.id);
                                closeWindow(context);
                              }
                            : null,
                        child: Text(tr('Sell')),
                      )
                    : null
              : canOpen
              ? PriceButton.price(
                  key: const Key('details-buy'),
                  price: engine.venturePrice(s, v.id),
                  onPressed: engine.canBuyVenture(s, v.id) ? buy : null,
                )
              : null,
        );
      }),
    );
  }
}

/// The running project with its progress, or three to choose from. Hidden
/// until projects open: the promotion says so.
class ProjectSection extends ConsumerWidget {
  const ProjectSection({super.key});

  static const Color _color = Color(0xFF7C3AED);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final s = ref.watch(gameControllerProvider);
    if (!engine.projectsOpen(s)) return const SizedBox.shrink();
    final project = s.story.project;
    if (project != null) {
      final tapsLeft = (project.workLeft / 100).ceil();
      final days =
          (project.untilMinute - s.elapsedMinutes) ~/ GameConfig.minutesPerDay;
      final late = days * 100 < project.size.days * 25;
      return PanelCard(
        title: tr('Your project'),
        children: [
          Padding(
            key: const Key('project-running'),
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.assignment_rounded,
                      color: _color,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        project.nameAfter(s.story.projectsDone),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '+${project.pay.formatCompact()}',
                      style: const TextStyle(
                        color: AppTheme.gain,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(
                    value: project.progress,
                    minHeight: 10,
                    color: _color,
                    backgroundColor: _color.withValues(alpha: 0.18),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tr(
                    '{taps} {taps|tap|taps} to go · {days} {days|day|days} '
                    'left',
                    {'taps': tapsLeft, 'days': days},
                  ),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: late ? AppTheme.loss : null,
                    fontWeight: late ? FontWeight.w800 : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }
    final role = engine.roleIndex(s);
    return PanelCard(
      title: tr('Projects'),
      children: [
        for (final size in engine.projectSizes(s))
          PanelRow(
            icon: Icons.assignment_rounded,
            color: _color,
            title: projectName(role, size, s.story.projectsDone),
            subtitle: tr('{taps} taps in {days} days · +{pay}', {
              'taps': size.taps,
              'days': size.days,
              'pay': engine.projectPay(s, size).formatCompact(),
            }),
            trailing: FilledButton.tonal(
              key: Key('project-${size.name}'),
              onPressed: () =>
                  ref.read(gameControllerProvider.notifier).startProject(size),
              child: Text(tr('Start')),
            ),
          ),
      ],
    );
  }
}

/// The running deal, or three levels of risk to choose from. Hidden until
/// the role before it opens.
class DealSection extends ConsumerWidget {
  const DealSection({super.key});

  static const Color _color = Color(0xFF0D9488);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final s = ref.watch(gameControllerProvider);
    final role = engine.roleIndex(s);
    if (role < dealsRoleIndex - 1) return const SizedBox.shrink();
    final deal = s.story.deal;
    final List<Widget> rows;
    if (!engine.dealsOpen(s)) {
      rows = [
        PanelRow(
          icon: Icons.handshake_rounded,
          color: _color,
          dimmed: true,
          title: tr('Deals'),
          subtitle: tr("Back other people's ideas"),
          trailing: LockBadge(tr(careerLadder[dealsRoleIndex].name)),
        ),
      ];
    } else if (deal != null) {
      final days =
          (deal.untilMinute - s.elapsedMinutes) ~/ GameConfig.minutesPerDay;
      rows = [
        PanelRow(
          key: const Key('deal-running'),
          icon: Icons.handshake_rounded,
          color: _color,
          title: tr('{risk} deal · {stake}', {
            'risk': tr(deal.risk.label),
            'stake': deal.stake.formatCompact(),
          }),
          subtitle: tr('You will know in {days} {days|day|days}', {
            'days': days,
          }),
        ),
      ];
    } else {
      final stake = engine.dealStake(s);
      rows = [
        for (final risk in DealRisk.values)
          PanelRow(
            icon: Icons.handshake_rounded,
            color: _color,
            title: tr('{risk} deal · {percent}% to win', {
              'risk': tr(risk.label),
              'percent': risk.chancePercent,
            }),
            subtitle: tr('Pays {win}x, or {loss} · {about}', {
              'win': _times(risk.winPercent),
              'loss': risk.losePercent == 0
                  ? tr('nothing')
                  : '${_times(risk.losePercent)}x',
              'about': tr(risk.description),
            }),
            trailing: PriceButton.price(
              key: Key('deal-${risk.name}'),
              price: stake,
              onPressed: engine.canMakeDeal(s)
                  ? () =>
                        ref.read(gameControllerProvider.notifier).makeDeal(risk)
                  : null,
            ),
          ),
      ];
    }
    return PanelCard(title: tr('Deals'), children: rows);
  }
}

/// Retiring: the happy end of a life. Shown from age 40, so it is a goal
/// before it is a choice.
class RetireRow extends ConsumerWidget {
  const RetireRow({super.key});

  static const int _shownFromAge = 40;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final (age, ready, free) = ref.watch(
      gameControllerProvider.select(
        (s) => (engine.ageYears(s), engine.canRetire(s), engine.isFree(s)),
      ),
    );
    if (age < _shownFromAge) return const SizedBox.shrink();
    final c = engine.config;
    return PanelCard(
      children: [
        PanelRow(
          key: const Key('retire-row'),
          icon: Icons.beach_access_rounded,
          color: AppTheme.gold,
          title: tr('Retire'),
          subtitle: ready
              ? free
                    ? tr('You made it. Stop any time')
                    : tr('You worked long enough. Stop any time')
              : free
              ? tr('You are free. Opens at age {age}', {'age': c.retireAge})
              : tr('From {age} if passive income covers your costs', {
                  'age': c.retireAge,
                }),
          trailing: ready
              ? FilledButton(
                  key: const Key('retire'),
                  onPressed: () => _confirm(context, ref),
                  child: Text(tr('Retire')),
                )
              : LockBadge(
                  free ? tr('Age {age}', {'age': c.retireAge}) : tr('Not yet'),
                ),
        ),
      ],
    );
  }

  Future<void> _confirm(BuildContext context, WidgetRef ref) async {
    final engine = ref.read(gameEngineProvider);
    final stars = engine.starsForNextLife(
      engine.retire(ref.read(gameControllerProvider)),
    );
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Retire now?')),
        content: Text(
          tr(
            'This life ends here, on your own terms, with everything you '
            'learned. Your next life starts with {bonus}.',
            {'bonus': experienceBonus(stars, engine.config)},
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => closeWindow(context, false),
            child: Text(tr('Keep working')),
          ),
          FilledButton(
            key: const Key('confirm-retire'),
            onPressed: () => closeWindow(context, true),
            child: Text(tr('Retire')),
          ),
        ],
      ),
    );
    if (sure == true) ref.read(gameControllerProvider.notifier).retire();
  }
}

/// 250 percent as `2.5`, the way the language writes it.
String _times(int percent) => '${percent / 100}'.replaceFirst(
  '.',
  appLanguage == AppLanguage.russian ? ',' : '.',
);
