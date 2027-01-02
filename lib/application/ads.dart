import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/tr.dart';
import '../domain/store_product.dart';
import 'game_controller.dart';

/// How showing one rewarded ad went.
enum AdResult {
  /// Watched long enough: give the reward.
  earned,

  /// Closed before the reward.
  closedEarly,

  /// There was no ad to show.
  noAd,
}

/// Rewarded video ads, behind an interface so the game can be tested
/// without an ad network.
abstract interface class AdGateway {
  /// Asks for consent where the law needs it (EU, UK), then starts the ad
  /// network. Returns whether ads can be shown.
  Future<bool> start();

  /// Shows one rewarded ad.
  Future<AdResult> showRewarded();

  /// Why the last ad did not load, such as "code 3: No fill", for the
  /// message to the player; null when it loaded.
  String? get lastProblem;

  /// Lets the player change their ad consent: Google's privacy options
  /// form where the law requires it, otherwise the consent form again.
  Future<void> showPrivacyOptions();

  Future<bool> canRequestAds();
}

/// The ad network, or null when there is none. The app contains no ad SDK for
/// now, so only tests supply one; see docs/development.md, Rewarded ads.
final adGatewayProvider = Provider<AdGateway?>((ref) => null);

enum AdStatus { loading, unavailable, ready }

@immutable
class AdState {
  const AdState({
    this.status = AdStatus.loading,
    this.showing,
    this.privacyOptions = false,
    this.message,
  });

  final AdStatus status;

  /// The reward whose ad is on screen now.
  final String? showing;

  /// Whether to offer a button to change ad consent.
  final bool privacyOptions;

  /// The last thing to tell the player, such as an ad that did not load.
  final String? message;
}

/// Shows rewarded ads and gives their rewards in the game.
class AdController extends Notifier<AdState> {
  @override
  AdState build() {
    final gateway = ref.watch(adGatewayProvider);
    if (gateway == null) {
      return const AdState(status: AdStatus.unavailable);
    }
    unawaited(_start(gateway));
    return const AdState();
  }

  Future<void> _start(AdGateway gateway) async {
    try {
      final ok = await gateway.start();
      state = AdState(
        status: ok ? AdStatus.ready : AdStatus.unavailable,
        privacyOptions: true,
      );
    } on Object catch (e) {
      debugPrint('Ads unavailable: $e');
      state = const AdState(status: AdStatus.unavailable);
    }
  }

  /// Shows an ad for the reward [id], and gives the reward if the player
  /// watched it.
  Future<void> watch(String id) async {
    final gateway = ref.read(adGatewayProvider);
    if (gateway == null ||
        state.status != AdStatus.ready ||
        state.showing != null ||
        adRewardById(id) == null) {
      return;
    }
    final game = ref.read(gameControllerProvider.notifier);
    if (ref
            .read(gameEngineProvider)
            .adWaitMinutes(ref.read(gameControllerProvider), id) >
        0) {
      return;
    }
    state = AdState(
      status: state.status,
      showing: id,
      privacyOptions: state.privacyOptions,
    );
    String? message;
    try {
      // The game waits while the ad plays.
      final result = await game.whilePaused(gateway.showRewarded);
      switch (result) {
        case AdResult.earned:
          await game.grantAdReward(id);
        case AdResult.closedEarly:
          message = tr('Watch the ad to the end to get the reward.');
        case AdResult.noAd:
          final why = gateway.lastProblem;
          message =
              '${tr('No ad right now. Please try again in a minute.')}'
              '${why == null ? '' : ' ($why)'}';
      }
    } on Object catch (e) {
      debugPrint('Ad failed: $e');
      message = tr('The ad could not be shown. Please try again.');
    }
    state = AdState(
      status: state.status,
      privacyOptions: state.privacyOptions,
      message: message,
    );
  }

  Future<void> showPrivacyOptions() async {
    final gateway = ref.read(adGatewayProvider);
    if (gateway == null) return;
    try {
      await gateway.showPrivacyOptions();
      state = AdState(
        status: await gateway.canRequestAds()
            ? AdStatus.ready
            : AdStatus.unavailable,
        privacyOptions: true,
      );
    } on Object catch (e) {
      debugPrint('Privacy options failed: $e');
    }
  }
}

final adControllerProvider = NotifierProvider<AdController, AdState>(
  AdController.new,
);
