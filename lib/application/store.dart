import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../l10n/tr.dart';
import '../domain/store_product.dart';
import 'game_controller.dart';

/// What happened to a purchase, as the store reports it.
enum PurchaseOutcome { pending, purchased, restored, canceled, failed }

/// One update about a purchase from the store.
@immutable
class StorePurchase {
  const StorePurchase({
    required this.productId,
    required this.purchaseId,
    required this.outcome,
    this.needsCompletion = false,
    this.handle,
  });

  final String productId;

  /// Identifies this purchase, so it is delivered only once.
  final String purchaseId;
  final PurchaseOutcome outcome;

  /// Whether the store waits for the app to confirm delivery.
  final bool needsCompletion;

  /// The store's own object, passed back when completing.
  final Object? handle;
}

/// The app store, behind an interface so the game can be tested without one.
abstract interface class StoreGateway {
  Stream<List<StorePurchase>> get purchases;
  Future<bool> isAvailable();

  /// Localized prices by product id, for the products the store knows.
  Future<Map<String, String>> prices(Set<String> ids);
  Future<void> buy(String productId, {required bool consumable});
  Future<void> restore();
  Future<void> complete(StorePurchase purchase);
}

/// Google Play and the App Store, through the official plugin.
final class PluginStoreGateway implements StoreGateway {
  PluginStoreGateway([InAppPurchase? iap])
    : _iap = iap ?? InAppPurchase.instance;

  final InAppPurchase _iap;
  final Map<String, ProductDetails> _details = {};

  @override
  Stream<List<StorePurchase>> get purchases => _iap.purchaseStream.map(
    (list) => [
      for (final p in list)
        StorePurchase(
          productId: p.productID,
          purchaseId:
              p.purchaseID ?? '${p.productID}@${p.transactionDate ?? ''}',
          outcome: switch (p.status) {
            PurchaseStatus.pending => PurchaseOutcome.pending,
            PurchaseStatus.purchased => PurchaseOutcome.purchased,
            PurchaseStatus.restored => PurchaseOutcome.restored,
            PurchaseStatus.canceled => PurchaseOutcome.canceled,
            PurchaseStatus.error => PurchaseOutcome.failed,
          },
          needsCompletion: p.pendingCompletePurchase,
          handle: p,
        ),
    ],
  );

  @override
  Future<bool> isAvailable() => _iap.isAvailable();

  @override
  Future<Map<String, String>> prices(Set<String> ids) async {
    final response = await _iap.queryProductDetails(ids);
    for (final d in response.productDetails) {
      _details[d.id] = d;
    }
    return {for (final d in response.productDetails) d.id: d.price};
  }

  @override
  Future<void> buy(String productId, {required bool consumable}) async {
    final details = _details[productId];
    if (details == null) throw StateError('Unknown product $productId');
    final param = PurchaseParam(productDetails: details);
    if (consumable) {
      await _iap.buyConsumable(purchaseParam: param);
    } else {
      await _iap.buyNonConsumable(purchaseParam: param);
    }
  }

  @override
  Future<void> restore() => _iap.restorePurchases();

  @override
  Future<void> complete(StorePurchase purchase) =>
      _iap.completePurchase(purchase.handle! as PurchaseDetails);
}

/// The store, or null when there is none (tests, unsupported platforms).
final storeGatewayProvider = Provider<StoreGateway?>((ref) => null);

enum StoreStatus { loading, unavailable, ready }

@immutable
class StoreState {
  const StoreState({
    this.status = StoreStatus.loading,
    this.prices = const {},
    this.busy = const {},
    this.message,
  });

  final StoreStatus status;

  /// Prices of the products that can be bought now.
  final Map<String, String> prices;

  /// Products with a purchase in progress.
  final Set<String> busy;

  /// The last thing to tell the player, such as a failed purchase.
  final String? message;

  StoreState copyWith({
    StoreStatus? status,
    Map<String, String>? prices,
    Set<String>? busy,
    String? message,
  }) => StoreState(
    status: status ?? this.status,
    prices: prices ?? this.prices,
    busy: busy ?? this.busy,
    message: message,
  );
}

/// Loads the products, starts purchases and delivers what was bought to the
/// game. A purchase is confirmed to the store only after it has been added
/// to the game and saved.
class StoreController extends Notifier<StoreState> {
  StreamSubscription<List<StorePurchase>>? _sub;

  @override
  StoreState build() {
    final gateway = ref.watch(storeGatewayProvider);
    if (gateway == null) {
      return const StoreState(status: StoreStatus.unavailable);
    }
    _sub = gateway.purchases.listen(
      _onPurchases,
      onError: (Object e) => debugPrint('Store error: $e'),
    );
    ref.onDispose(() => _sub?.cancel());
    unawaited(_load(gateway));
    return const StoreState();
  }

  Future<void> _load(StoreGateway gateway) async {
    try {
      if (!await gateway.isAvailable()) {
        state = state.copyWith(status: StoreStatus.unavailable);
        return;
      }
      final prices = await gateway.prices({
        for (final p in storeProducts) p.id,
      });
      state = state.copyWith(status: StoreStatus.ready, prices: prices);
    } on Object catch (e) {
      debugPrint('Store unavailable: $e');
      state = state.copyWith(status: StoreStatus.unavailable);
    }
  }

  Future<void> buy(String productId) async {
    final gateway = ref.read(storeGatewayProvider);
    final product = storeProductById(productId);
    if (gateway == null || product == null) return;
    if (!state.prices.containsKey(productId)) return;
    state = state.copyWith(busy: {...state.busy, productId});
    try {
      await gateway.buy(productId, consumable: product.consumable);
    } on Object catch (e) {
      debugPrint('Purchase failed to start: $e');
      state = state.copyWith(
        busy: {...state.busy}..remove(productId),
        message: tr('The purchase could not be started. Please try again.'),
      );
    }
  }

  Future<void> restore() async {
    final gateway = ref.read(storeGatewayProvider);
    if (gateway == null) return;
    try {
      await gateway.restore();
      state = state.copyWith(message: tr('Purchases restored.'));
    } on Object catch (e) {
      debugPrint('Restore failed: $e');
      state = state.copyWith(message: tr('Could not restore purchases.'));
    }
  }

  Future<void> _onPurchases(List<StorePurchase> purchases) async {
    final gateway = ref.read(storeGatewayProvider);
    for (final p in purchases) {
      String? message;
      switch (p.outcome) {
        case PurchaseOutcome.pending:
          continue;
        case PurchaseOutcome.purchased:
        case PurchaseOutcome.restored:
          await ref
              .read(gameControllerProvider.notifier)
              .grantPurchase(p.productId, p.purchaseId);
          final title = storeProductById(p.productId)?.title;
          if (p.outcome == PurchaseOutcome.purchased && title != null) {
            message = tr('Thank you! {title} added.', {'title': tr(title)});
          }
        case PurchaseOutcome.canceled:
          break;
        case PurchaseOutcome.failed:
          message = tr('The purchase did not go through.');
      }
      if (p.needsCompletion && gateway != null) {
        try {
          await gateway.complete(p);
        } on Object catch (e) {
          debugPrint('Completing purchase failed: $e');
        }
      }
      state = state.copyWith(
        busy: {...state.busy}..remove(p.productId),
        message: message ?? state.message,
      );
    }
  }
}

final storeControllerProvider = NotifierProvider<StoreController, StoreState>(
  StoreController.new,
);
