import 'package:tap_to_freedom/domain/game_engine.dart';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/application/game_controller.dart';
import 'package:tap_to_freedom/application/store.dart';
import 'package:tap_to_freedom/domain/money.dart';

import '../support/round_numbers.dart';

class _FakeGateway implements StoreGateway {
  _FakeGateway({this.available = true});

  final bool available;
  final controller = StreamController<List<StorePurchase>>.broadcast();
  final bought = <String>[];
  final completed = <String>[];
  int restores = 0;

  @override
  Stream<List<StorePurchase>> get purchases => controller.stream;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<Map<String, String>> prices(Set<String> ids) async => {
    'cash_small': r'$0.99',
    'golden_briefcase': r'$4.99',
  };

  @override
  Future<void> buy(String productId, {required bool consumable}) async =>
      bought.add(productId);

  @override
  Future<void> restore() async => restores++;

  @override
  Future<void> complete(StorePurchase purchase) async =>
      completed.add(purchase.purchaseId);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  ProviderContainer make(StoreGateway? gateway) {
    final c = ProviderContainer(
      overrides: [
        gameEngineProvider.overrideWithValue(const GameEngine(roundNumbers)),
        storeGatewayProvider.overrideWithValue(gateway),
        welcomeEnabledProvider.overrideWithValue(false),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('without a store, nothing can be bought', () {
    final c = make(null);
    expect(c.read(storeControllerProvider).status, StoreStatus.unavailable);
  });

  test('a store that is not available says so', () async {
    final c = make(_FakeGateway(available: false));
    c.read(storeControllerProvider);
    await settle();
    expect(c.read(storeControllerProvider).status, StoreStatus.unavailable);
  });

  test('loads prices, and only products with a price can be bought', () async {
    final gateway = _FakeGateway();
    final c = make(gateway);
    c.read(storeControllerProvider);
    await settle();
    final state = c.read(storeControllerProvider);
    expect(state.status, StoreStatus.ready);
    expect(state.prices['cash_small'], r'$0.99');

    await c.read(storeControllerProvider.notifier).buy('cash_large');
    expect(gateway.bought, isEmpty);
    await c.read(storeControllerProvider.notifier).buy('cash_small');
    expect(gateway.bought, ['cash_small']);
    expect(c.read(storeControllerProvider).busy, {'cash_small'});
  });

  test('a purchase is delivered once, then confirmed to the store', () async {
    final gateway = _FakeGateway();
    final c = make(gateway);
    c.read(storeControllerProvider);
    await settle();

    const purchase = StorePurchase(
      productId: 'cash_small',
      purchaseId: 'GPA.1',
      outcome: PurchaseOutcome.purchased,
      needsCompletion: true,
    );
    gateway.controller.add([purchase]);
    await settle();
    gateway.controller.add([purchase]);
    await settle();

    expect(c.read(gameControllerProvider).balance, const Money.dollars(510));
    expect(gateway.completed, ['GPA.1', 'GPA.1']);
    expect(c.read(storeControllerProvider).message, contains('Pocket money'));
  });

  test('a failed purchase gives nothing and tells the player', () async {
    final gateway = _FakeGateway();
    final c = make(gateway);
    c.read(storeControllerProvider);
    await settle();

    gateway.controller.add([
      const StorePurchase(
        productId: 'cash_small',
        purchaseId: 'x',
        outcome: PurchaseOutcome.failed,
      ),
    ]);
    await settle();

    expect(c.read(gameControllerProvider).balance, const Money.dollars(10));
    expect(c.read(storeControllerProvider).message, isNotNull);
  });
}
