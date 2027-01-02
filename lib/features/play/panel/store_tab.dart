import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/close_window.dart';
import '../../../application/ads.dart';
import '../../../application/game_controller.dart';
import '../../../application/store.dart';
import '../../../domain/money.dart';
import '../../../domain/store_product.dart';
import 'details_dialog.dart';
import 'panel_row.dart';
import '../../../l10n/tr.dart';

/// Rewards for watching an ad, and real-money purchases through Google
/// Play or the App Store.
///
/// A product can only be bought when the store has it and gives a price;
/// until then its button stays off and the tab says why. Ads work the same
/// way: no ad network, no button.
class StoreTab extends ConsumerWidget {
  const StoreTab({super.key});

  static const Map<String, (IconData, Color)> _looks = {
    'cash_small': (Icons.payments_rounded, Color(0xFF22C55E)),
    'cash_large': (Icons.account_balance_wallet_rounded, Color(0xFF0EA5E9)),
    'golden_briefcase': (Icons.work_rounded, Color(0xFFF59E0B)),
    'boss_cousin': (Icons.family_restroom_rounded, Color(0xFFEC4899)),
    inTheZoneAd: (Icons.headphones_rounded, Color(0xFF8B5CF6)),
    luckyCoinAd: (Icons.toll_rounded, Color(0xFFEAB308)),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeControllerProvider);
    final perks = ref.watch(gameControllerProvider.select((s) => s.perks));
    final engine = ref.watch(gameEngineProvider);
    final netWorth = ref.watch(gameControllerProvider.select(engine.netWorth));
    final controller = ref.read(storeControllerProvider.notifier);
    final ads = ref.watch(adControllerProvider);

    final status = switch (store.status) {
      StoreStatus.loading => tr('Connecting to the store…'),
      StoreStatus.unavailable => tr(
        'The store is not available right now. Purchases open once the app '
        'is in Google Play or the App Store.',
      ),
      StoreStatus.ready when store.prices.isEmpty => tr(
        'Nothing is for sale yet.',
      ),
      StoreStatus.ready => null,
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
      children: [
        for (final reward in adRewards)
          _AdRow(
            reward: reward,
            look: _looks[reward.id] ?? (Icons.star_rounded, Colors.amber),
            ads: ads,
          ),
        if (ads.status == AdStatus.unavailable)
          Text(
            ads.privacyOptions
                ? tr(
                    'Ads are off. To turn them on, allow ads in Ad privacy '
                    'settings.',
                  )
                : tr('Rewarded ads coming soon.'),
            key: const Key('ads-status'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        if (ads.message != null)
          Text(
            ads.message!,
            key: const Key('ads-message'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        if (ads.privacyOptions)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              key: const Key('ad-privacy'),
              onPressed: ref
                  .read(adControllerProvider.notifier)
                  .showPrivacyOptions,
              child: Text(tr('Ad privacy settings')),
            ),
          ),
        const Divider(height: 16),
        if (status != null)
          Text(
            status,
            key: const Key('store-status'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        if (store.message != null)
          Text(
            store.message!,
            key: const Key('store-message'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        for (final product in storeProducts)
          _ProductRow(
            product: product,
            look: _looks[product.id] ?? (Icons.star_rounded, Colors.amber),
            price: store.prices[product.id],
            busy: store.busy.contains(product.id),
            owned: product.perk != null && perks.contains(product.perk),
            cashNow: product.cashFor(netWorth),
            onBuy: () => controller.buy(product.id),
          ),
        if (store.status == StoreStatus.ready) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: controller.restore,
              child: Text(tr('Restore purchases')),
            ),
          ),
          Text(
            tr(
              'Bought the Golden briefcase or the Boss\'s cousin before, on '
              'another phone or before reinstalling? Restore gets them back '
              'for free.',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({
    required this.product,
    required this.look,
    required this.price,
    required this.busy,
    required this.owned,
    required this.cashNow,
    required this.onBuy,
  });

  final StoreProductSpec product;
  final (IconData, Color) look;
  final String? price;
  final bool busy;
  final bool owned;
  final Money cashNow;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = look;
    final Widget trailing;
    if (owned) {
      trailing = DoneBadge(tr('Owned'));
    } else if (busy) {
      trailing = const SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(strokeWidth: 3),
      );
    } else {
      trailing = PriceButton(
        key: Key('store-${product.id}'),
        icon: null,
        label: price ?? tr('Unavailable'),
        onPressed: price == null ? null : onBuy,
      );
    }
    return PanelRow(
      icon: icon,
      color: color,
      title: tr(product.title),
      subtitle: tr(product.flavor),
      italicSubtitle: true,
      trailing: trailing,
      onTap: () => showDetails(
        context,
        (context, ref) => DetailsCard(
          icon: icon,
          color: color,
          title: tr(product.title),
          flavor: tr(product.flavor),
          description: tr(product.description),
          facts: [
            if (product.cashPercent > 0)
              (tr('You would get now'), cashNow.format()),
            (tr('Price'), price ?? tr('Unavailable')),
          ],
          note: owned
              ? tr('You own it.')
              : tr('Paid with real money through {store}.', {
                  'store': Theme.of(context).platform == TargetPlatform.iOS
                      ? tr('App Store')
                      : tr('Google Play'),
                }),
          action: owned || price == null || busy
              ? null
              : PriceButton(
                  key: const Key('details-buy'),
                  icon: null,
                  label: price!,
                  onPressed: () {
                    closeWindow(context);
                    onBuy();
                  },
                ),
        ),
      ),
    );
  }
}

/// A reward for watching an ad, with its cool-down.
class _AdRow extends ConsumerWidget {
  const _AdRow({required this.reward, required this.look, required this.ads});

  final AdRewardSpec reward;
  final (IconData, Color) look;
  final AdState ads;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final state = ref.watch(gameControllerProvider);
    final perTick = engine.config.gameMinutesPerTick;
    int seconds(int minutes) => (minutes + perTick - 1) ~/ perTick;
    final wait = seconds(engine.adWaitMinutes(state, reward.id));
    final zoneLeft = reward.id == inTheZoneAd && engine.inTheZone(state)
        ? seconds(state.boostUntilMinute - state.elapsedMinutes)
        : 0;
    final unavailable = ads.status == AdStatus.unavailable;
    final canWatch = ads.status == AdStatus.ready && ads.showing == null;
    void watch() => ref.read(adControllerProvider.notifier).watch(reward.id);

    final Widget trailing;
    if (ads.showing == reward.id) {
      trailing = const SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(strokeWidth: 3),
      );
    } else if (zoneLeft > 0) {
      trailing = DoneBadge(
        tr('On · {seconds}s', {'seconds': zoneLeft}),
        key: Key('ad-on-${reward.id}'),
      );
    } else if (wait > 0) {
      trailing = FilledButton(
        key: Key('ad-${reward.id}'),
        onPressed: null,
        child: Text(_clock(wait)),
      );
    } else {
      trailing = FilledButton.icon(
        key: Key('ad-${reward.id}'),
        onPressed: canWatch ? watch : null,
        icon: const Icon(Icons.play_circle_rounded, size: 18),
        label: Text(unavailable ? tr('Coming soon') : tr('Watch ad')),
      );
    }

    final (icon, color) = look;
    final cooldown = engine.config.adCooldownTicks ~/ 60;
    return PanelRow(
      icon: icon,
      color: color,
      title: tr(reward.title),
      subtitle: tr(reward.flavor),
      italicSubtitle: true,
      trailing: trailing,
      onTap: () => showDetails(
        context,
        (context, ref) => DetailsCard(
          icon: icon,
          color: color,
          title: tr(reward.title),
          flavor: tr(reward.flavor),
          description: tr(reward.description),
          facts: [
            if (reward.id == luckyCoinAd)
              (
                tr('You would get now'),
                engine
                    .luckyCoinCash(ref.watch(gameControllerProvider))
                    .format(),
              ),
            if (reward.id == inTheZoneAd)
              (
                tr('Per tap while in the zone'),
                engine
                    .usualRatePerClick(ref.watch(gameControllerProvider))
                    .times(2)
                    .format(),
              ),
            (
              tr('Ready again after'),
              tr('{minutes} minutes', {'minutes': cooldown}),
            ),
          ],
          note: unavailable
              ? tr('Rewarded ads are currently unavailable.')
              : tr('Watch a short ad to get it.'),
          action: wait > 0 || zoneLeft > 0 || !canWatch
              ? null
              : FilledButton.icon(
                  key: const Key('details-watch'),
                  onPressed: () {
                    closeWindow(context);
                    watch();
                  },
                  icon: const Icon(Icons.play_circle_rounded, size: 18),
                  label: Text(tr('Watch ad')),
                ),
        ),
      ),
    );
  }

  static String _clock(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}
