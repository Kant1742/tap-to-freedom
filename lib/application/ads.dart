import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:yandex_mobileads/mobile_ads.dart' as ya;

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

/// Google AdMob, through the official plugin, with Yandex Ads asked when
/// AdMob has no ad (Google serves no ads in some countries, such as
/// Russia). Google's consent form covers both.
///
/// Production ad unit IDs are supplied using --dart-define. Without IDs,
/// the ad buttons remain unavailable; no demo ads are requested.
final class PhoneAdGateway implements AdGateway {
  final YandexRewardedAds _yandex = YandexRewardedAds();

  static String get _rewardedUnit => defaultTargetPlatform == TargetPlatform.iOS
      ? const String.fromEnvironment('ADMOB_IOS_REWARDED_ID')
      : const String.fromEnvironment('ADMOB_ANDROID_REWARDED_ID');

  static bool get _hasGoogleUnit => _rewardedUnit.isNotEmpty;
  static bool get configured => _hasGoogleUnit || YandexRewardedAds.configured;

  RewardedAd? _ready;
  Future<RewardedAd?>? _loading;

  @override
  String? lastProblem;

  @override
  Future<bool> start() async {
    if (!configured) {
      lastProblem = 'Ad units are not configured yet.';
      return false;
    }
    await _askConsent();
    if (!await ConsentInformation.instance.canRequestAds()) return false;
    if (_hasGoogleUnit) {
      await MobileAds.instance.initialize();
      unawaited(_load());
    }
    if (YandexRewardedAds.configured) {
      await _yandex.start(consent: await _personalAdsAllowed());
    }
    return true;
  }

  /// Personal ads only where no consent is needed (outside the EU and UK);
  /// elsewhere Yandex shows non-personal ads.
  static Future<bool> _personalAdsAllowed() async =>
      await ConsentInformation.instance.getConsentStatus() ==
      ConsentStatus.notRequired;

  /// Updates the consent status and shows Google's form if it is needed.
  Future<void> _askConsent() async {
    final consent = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => ConsentForm.loadAndShowConsentFormIfRequired((error) {
        if (error != null) debugPrint('Consent form: ${error.message}');
        consent.complete();
      }),
      (error) {
        debugPrint('Consent update: ${error.message}');
        consent.complete();
      },
    );
    await consent.future;
  }

  Future<RewardedAd?> _load() {
    if (!_hasGoogleUnit) return Future.value(null);
    if (_ready != null) return Future.value(_ready);
    return _loading ??= () {
      final done = Completer<RewardedAd?>();
      RewardedAd.load(
        adUnitId: _rewardedUnit,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            _ready = ad;
            lastProblem = null;
            done.complete(ad);
          },
          onAdFailedToLoad: (error) {
            debugPrint('Ad failed to load: ${error.message}');
            lastProblem = 'code ${error.code}: ${error.message}';
            done.complete(null);
          },
        ),
      );
      return done.future.whenComplete(() => _loading = null);
    }();
  }

  @override
  Future<AdResult> showRewarded() async {
    final ad = await _load();
    if (ad == null) {
      final google = _hasGoogleUnit ? lastProblem : 'not configured';
      final result = await _yandex.show();
      if (result == AdResult.noAd) {
        lastProblem = 'Google $google; Yandex ${_yandex.lastProblem}';
      }
      return result;
    }
    _ready = null;
    var earned = false;
    final closed = Completer<void>();
    lastProblem = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        closed.complete();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('Ad failed to show: ${error.message}');
        lastProblem = 'code ${error.code}: ${error.message}';
        ad.dispose();
        closed.complete();
      },
    );
    await ad.show(onUserEarnedReward: (_, _) => earned = true);
    await closed.future;
    // The next ad loads in the background, ready for next time.
    unawaited(_load());
    if (earned) return AdResult.earned;
    return lastProblem == null ? AdResult.closedEarly : AdResult.noAd;
  }

  @override
  Future<void> showPrivacyOptions() async {
    final required =
        await ConsentInformation.instance
            .getPrivacyOptionsRequirementStatus() ==
        PrivacyOptionsRequirementStatus.required;
    if (required) {
      await ConsentForm.showPrivacyOptionsForm((error) {
        if (error != null) debugPrint('Privacy options: ${error.message}');
      });
    } else {
      // Forget the earlier answer and ask again.
      await ConsentInformation.instance.reset();
      await _askConsent();
    }
    if (await ConsentInformation.instance.canRequestAds()) {
      if (_hasGoogleUnit) {
        await MobileAds.instance.initialize();
        unawaited(_load());
      }
      if (YandexRewardedAds.configured) {
        await _yandex.start(consent: await _personalAdsAllowed());
      }
    }
  }

  /// Whether ads may be requested with the consent given so far.
  @override
  Future<bool> canRequestAds() => ConsentInformation.instance.canRequestAds();
}

/// Rewarded ads from the Yandex Advertising Network.
///
/// Supply YANDEX_REWARDED_ID with --dart-define to enable this network.
/// No test ad unit is bundled.
final class YandexRewardedAds {
  static const String _unit = String.fromEnvironment('YANDEX_REWARDED_ID');
  static bool get configured => _unit.isNotEmpty;

  ya.RewardedAdLoader? _loader;
  ya.RewardedAd? _ready;
  Future<ya.RewardedAd?>? _loading;

  /// Why the last ad did not load or show; null when it did.
  String? lastProblem;

  /// Sets whether ads may be personal, and starts the SDK. Ads load only
  /// when needed: Yandex is asked only when AdMob has none.
  Future<void> start({required bool consent}) async {
    if (!configured) return;
    await ya.YandexAds.setUserConsent(consent);
    await ya.YandexAds.initialize();
    _loader ??= ya.RewardedAdLoader();
  }

  Future<ya.RewardedAd?> _load() {
    final loader = _loader;
    if (!configured || loader == null) return Future.value(null);
    if (_ready != null) return Future.value(_ready);
    return _loading ??= () async {
      try {
        final ad = await loader.loadAd(
          adRequest: const ya.AdRequest(adUnitId: _unit),
        );
        _ready = ad;
        lastProblem = null;
        return ad;
      } on ya.AdRequestError catch (e) {
        debugPrint('Yandex ad failed to load: $e');
        lastProblem = 'code ${e.code}: ${e.description}';
        return null;
      } finally {
        _loading = null;
      }
    }();
  }

  Future<AdResult> show() async {
    final ad = await _load();
    if (ad == null) {
      lastProblem ??= 'not started';
      return AdResult.noAd;
    }
    _ready = null;
    lastProblem = null;
    await ad.setAdEventListener(
      eventListener: ya.RewardedAdEventListener(
        onAdFailedToShow: (error) {
          debugPrint('Yandex ad failed to show: $error');
          lastProblem = error.description;
        },
      ),
    );
    await ad.show();
    final reward = await ad.waitForDismiss();
    await ad.destroy();
    // Google had no ad this time; have the next Yandex ad ready.
    unawaited(_load());
    if (reward != null) return AdResult.earned;
    return lastProblem == null ? AdResult.closedEarly : AdResult.noAd;
  }
}

/// The ad network, or null when there is none (tests, unsupported
/// platforms).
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
    final missing = gateway is PhoneAdGateway && !PhoneAdGateway.configured;
    if (gateway == null || missing) {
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
          message = 'Watch the ad to the end to get the reward.';
        case AdResult.noAd:
          final why = gateway.lastProblem;
          message =
              'No ad right now. Please try again in a minute.'
              '${why == null ? '' : ' ($why)'}';
      }
    } on Object catch (e) {
      debugPrint('Ad failed: $e');
      message = 'The ad could not be shown. Please try again.';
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
