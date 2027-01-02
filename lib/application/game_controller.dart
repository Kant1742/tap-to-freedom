import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/tr.dart';
import '../domain/game_config.dart';
import '../domain/game_engine.dart';
import '../domain/game_state.dart';
import '../domain/investment.dart';
import '../domain/life.dart';
import '../domain/child.dart';
import '../domain/life_event.dart';
import '../domain/money.dart';
import '../domain/scenario.dart';
import '../domain/place_rules.dart';
import '../domain/scenario_rules.dart';
import '../domain/story_rules.dart';
import '../domain/story_state.dart';
import '../domain/venture.dart';
import 'game_store.dart';

/// The rules engine. Overridable in tests with a different config.
final gameEngineProvider = Provider<GameEngine>((ref) => const GameEngine());

/// Real time between game ticks. Each tick advances the game by
/// `GameConfig.gameMinutesPerTick` in-game minutes.
final tickIntervalProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 1),
);

/// Where the game is saved. Null means saving is off (as in most tests).
final gameStoreProvider = Provider<GameStore?>((ref) => null);

/// The game loaded at startup, or null to start a new game.
final initialGameProvider = Provider<GameState?>((ref) => null);

/// A life saved under older rules, which an update of the game replaces
/// with a new one; null otherwise. What was paid for moves over.
final replacedGameProvider = Provider<GameState?>((ref) => null);

/// Whether a brand-new game opens with the welcome message. Tests that are
/// not about the welcome turn it off.
final welcomeEnabledProvider = Provider<bool>((ref) => true);

/// The seed of a new game's markets; null picks a random one. Tests set
/// it so markets repeat.
final newGameSeedProvider = Provider<int?>((ref) => null);

/// The real clock, replaceable in tests.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// What to tell the player on return: what the bank earned while the app was
/// closed and, after a long break, how the last visit went.
final class AwayReport {
  const AwayReport({
    required this.realSeconds,
    required this.interest,
    required this.capped,
    this.visit,
    this.lastVisitEarned,
  });

  /// Real time away, counted up to the limit.
  final int realSeconds;
  final Money interest;

  /// Whether the player was away longer than the bank keeps earning.
  final bool capped;

  /// After a long break, the number of the visit that starts now; null after
  /// a short one.
  final int? visit;

  /// What the last visit earned, when that is known.
  final Money? lastVisitEarned;
}

/// Real time between autosaves while playing.
final autosaveIntervalProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 10),
);

/// What a [StoryNews] is about.
enum StoryKind { projectDone, projectLate, dealWon, dealLost, event }

/// A short message about a project, a deal or an event that ended.
final class StoryNews {
  const StoryNews(this.kind, this.title, this.text);

  final StoryKind kind;
  final String title;
  final String text;
}

/// Holds the running game and turns player actions and the passing of real
/// time into engine calls.
///
/// Time only passes while the app is in the foreground: the game pauses
/// while it is closed. Progress is saved every few seconds and whenever the
/// player leaves the app.
class GameController extends Notifier<GameState> {
  Timer? _ticker;
  Timer? _autosave;
  Timer? _eventClock;
  AppLifecycleListener? _lifecycle;
  GameState? _lastSaved;

  /// False for a new life until the player has chosen a scenario and read
  /// the welcome message; time does not pass before that.
  bool _started = false;

  /// When the player last left the app, while it stayed in memory.
  DateTime? _leftAt;

  /// Set when there is something to tell on return: bank interest, or a
  /// break long enough for a welcome back. The message clears it.
  final ValueNotifier<AwayReport?> awayReport = ValueNotifier(null);

  DateTime _now() => ref.read(clockProvider)();
  Duration _interval = const Duration(seconds: 1);

  GameEngine get _engine => ref.read(gameEngineProvider);

  @override
  GameState build() {
    final interval = ref.watch(tickIntervalProvider);
    _interval = interval;
    final autosaveInterval = ref.watch(autosaveIntervalProvider);
    final loaded = ref.read(initialGameProvider);
    // A save made before the player chose a scenario still waits for that.
    _started =
        loaded?.story.scenario != null || !ref.read(welcomeEnabledProvider);
    _startTicker(interval);
    _autosave = Timer.periodic(autosaveInterval, (_) => unawaited(save()));
    _eventClock = Timer.periodic(interval, (_) => _eventBeat());
    if (loaded != null) _watchEvent(loaded.story.pendingEvent);
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _returned();
        _startTicker(interval);
      },
      onInactive: _leave,
      onHide: _leave,
      onPause: _leave,
    );
    ref.onDispose(() {
      _stopTicker();
      _autosave?.cancel();
      _autosave = null;
      _eventClock?.cancel();
      _eventClock = null;
      _lifecycle?.dispose();
      _lifecycle = null;
      awayReport.dispose();
      dividendNotice.dispose();
      holidayNotice.dispose();
      storyNotice.dispose();
      eventSecondsLeft.dispose();
      eventTimeUp.dispose();
      debtSaleNotice.dispose();
    });
    final engine = ref.read(gameEngineProvider);
    _lastSaved = loaded;
    // Goals an older save already met are recorded without a celebration.
    if (loaded == null) {
      final seed = ref.read(newGameSeedProvider) ?? _freshSeed();
      final fresh = engine.newGame(seed: seed, scenario: _firstScenario);
      final replaced = ref.read(replacedGameProvider);
      _replacedByUpdate = replaced != null;
      return engine.withNewAchievements(
        replaced == null
            ? fresh
            : fresh.copyWith(
                perks: replaced.perks,
                grantedPurchases: replaced.grantedPurchases,
              ),
      );
    }
    var game = _withSeed(engine.withKnownUpgradesOnly(loaded));
    final lastSeen = loaded.lastSeenMs;
    if (lastSeen != null) {
      game = _comeBack(
        game,
        _now().millisecondsSinceEpoch ~/ 1000 - lastSeen ~/ 1000,
      );
    }
    return engine.withNewAchievements(game);
  }

  /// A random starting point for the markets, so every game differs.
  static int _freshSeed() => Random().nextInt(1 << 31) + 2;

  /// Saves from before investing all start with seed 1; give them their own.
  static GameState _withSeed(GameState loaded) =>
      loaded.rngSeed == 1 ? loaded.copyWith(rngSeed: _freshSeed()) : loaded;

  /// Pays the bank interest for [seconds] away, starts a new visit after a
  /// long break, and reports both.
  GameState _comeBack(GameState game, int seconds) {
    final interest = _engine.awayInterest(game, seconds);
    final newVisit =
        seconds >= _engine.config.newVisitRealSeconds &&
        _started &&
        !game.isOver;
    if (interest <= Money.zero && !newVisit) return game;
    final max = _engine.config.awayMaxRealSeconds;
    final earnedBefore = game.visit.earnedBefore;
    final paid = _engine.collectAwayInterest(game, interest);
    final next = newVisit ? _engine.startVisit(paid) : paid;
    // A report nobody has read yet goes on in this one.
    final unread = awayReport.value;
    awayReport.value = AwayReport(
      realSeconds: seconds > max ? max : seconds,
      interest: interest + (unread?.interest ?? Money.zero),
      capped: seconds > max,
      visit: newVisit ? next.visit.number : unread?.visit,
      lastVisitEarned:
          unread?.lastVisitEarned ??
          (newVisit && earnedBefore != null
              ? game.earned - earnedBefore
              : null),
    );
    return next;
  }

  /// Back in the app after leaving it open in the background.
  void _returned() {
    final left = _leftAt;
    _leftAt = null;
    if (left == null || !_started) return;
    final seconds = _now().difference(left).inSeconds;
    // A glance at the notifications is not time away.
    if (seconds < 60) return;
    _apply(_comeBack(state, seconds));
  }

  /// Saves the game if it changed since the last save, stamped with the
  /// time so interest while away can be paid on the next start.
  Future<void> save() async {
    final store = ref.read(gameStoreProvider);
    final current = state;
    if (store == null || current == _lastSaved) return;
    _lastSaved = current;
    try {
      await store.save(
        current.copyWith(lastSeenMs: _now().millisecondsSinceEpoch),
      );
    } on Object catch (e) {
      // Try again on the next autosave rather than crash the game.
      if (_lastSaved == current) _lastSaved = null;
      debugPrint('Saving failed: $e');
    }
  }

  void _leave() {
    _stopTicker();
    // Leaving passes through several steps; save once, with a fresh time
    // stamp.
    if (_leftAt != null) return;
    _leftAt = _now();
    _lastSaved = null;
    unawaited(save());
  }

  /// Runs [action] with game time stopped, such as while an ad plays.
  Future<T> whilePaused<T>(Future<T> Function() action) async {
    pause();
    try {
      return await action();
    } finally {
      resume();
    }
  }

  /// How many things on screen are holding the clock.
  int _pauses = 0;

  /// Stops game time until [resume] is called as many times as this.
  void pause() {
    _pauses++;
    _stopTicker();
  }

  void resume() {
    _pauses--;
    _startTicker(_interval);
  }

  /// Whether game time is passing right now.
  bool get isRunning => _ticker != null;

  bool _replacedByUpdate = false;

  /// Whether this new life replaces one from older rules, so the welcome
  /// message can say why.
  bool get replacedByUpdate => _replacedByUpdate;

  /// Whether the game is still waiting for the player to start it.
  bool get waitingToStart => !_started;

  /// Starts time for a new game, after the welcome message, and saves at
  /// once so the welcome is not shown again.
  void startPlaying() {
    if (_started) return;
    _started = true;
    _startTicker(_interval);
    unawaited(save());
  }

  /// Every change goes through here, so new achievements are recorded the
  /// moment they are reached.
  void _apply(GameState next) {
    final before = state;
    final after = _engine.withNewAchievements(
      _engine.withGoalChecked(_engine.withWealthMilestones(next)),
    );
    final day = before.elapsedMinutes ~/ GameConfig.minutesPerDay;
    final nextDay = after.elapsedMinutes ~/ GameConfig.minutesPerDay;
    for (var d = day + 1; d <= nextDay; d++) {
      if (_engine.isHolidayDay(after, d)) {
        holidayNotice.value = _engine
            .lifeChoice(after, LifeCategory.holidays)
            .name;
      }
    }
    _reportStory(before.story, after.story);
    _watchEvent(after.story.pendingEvent);
    if (after.isOver && !before.isOver) {
      _stopTicker();
      _lastSaved = null;
      unawaited(save());
    }
    final dividends = _dividends(after) - _dividends(before);
    if (dividends > Money.zero) {
      dividendNotice.value = (dividendNotice.value ?? Money.zero) + dividends;
    }
    state = after;
  }

  /// Tells the player how a project or a deal ended.
  void _reportStory(StoryState before, StoryState after) {
    final project = before.project;
    if (project != null && after.project == null) {
      final name = project.nameAfter(before.projectsDone);
      storyNotice.value = after.projectsDone > before.projectsDone
          ? StoryNews(
              StoryKind.projectDone,
              '+${project.pay.format()}',
              tr('{name}: done!', {'name': name}),
            )
          : StoryNews(
              StoryKind.projectLate,
              tr('Out of time'),
              tr('{name}: no bonus.', {'name': name}),
            );
    }
    final deal = before.deal;
    if (deal != null && after.deal == null) {
      final result = after.dealProfit - before.dealProfit;
      storyNotice.value = result.isNegative
          ? StoryNews(
              StoryKind.dealLost,
              result.format(),
              tr('Your deal failed.'),
            )
          : StoryNews(
              StoryKind.dealWon,
              '+${result.format()}',
              tr('Your deal paid off!'),
            );
    }
  }

  /// How a project or deal just ended, for a notice. The notice clears it.
  final ValueNotifier<StoryNews?> storyNotice = ValueNotifier(null);

  /// A forced sale that just paid back the debt, for a message. The message
  /// clears it.
  final ValueNotifier<DebtSale?> debtSaleNotice = ValueNotifier(null);

  /// Dividends paid so far by all investments that pay them.
  Money _dividends(GameState s) => _engine.config.investments
      .where((i) => i.kind == InvestmentKind.market)
      .fold(Money.zero, (sum, i) => sum + s.returnsOf(i.id).paidOut);

  /// Dividends paid since the player last saw a notice. The notice clears
  /// it.
  final ValueNotifier<Money?> dividendNotice = ValueNotifier(null);

  /// The holiday just taken, by name, for a notice. The notice clears it.
  final ValueNotifier<String?> holidayNotice = ValueNotifier(null);

  void click() => _apply(_engine.click(state));

  /// Switches a life choice (housing, food, health care or holidays).
  void chooseLife(String id) {
    if (_engine.isLifeOptionUnlocked(state, id) && !state.isOver) {
      _apply(_engine.chooseLife(state, id));
    }
  }

  /// Buys or does booster [id] (a consumable, an action or an upgrade).
  void useBooster(String id) {
    if (_engine.canUseBooster(state, id)) {
      _apply(_engine.useBooster(state, id));
    }
  }

  /// Switches an upgrade such as the standing desk off or on.
  void toggleUpgrade(String id) {
    if (_engine.ownsUpgrade(state, id) && _engine.boosterById(id).switchable) {
      _apply(_engine.toggleUpgrade(state, id));
    }
  }

  /// Ends this life and starts the next one from the beginning: after the
  /// life is over, with the stars it earned, or from Settings once the
  /// player confirmed it. What was bought in the store is kept. Time
  /// waits for the welcome message, as in a brand-new game.
  Future<void> startNewLife() async {
    _stopTicker();
    _started = !ref.read(welcomeEnabledProvider);
    _replacedByUpdate = false;
    final seed = ref.read(newGameSeedProvider) ?? _freshSeed();
    state = _engine.withNewAchievements(
      _engine.nextLife(state, seed: seed, scenario: _firstScenario),
    );
    awayReport.value = null;
    dividendNotice.value = null;
    holidayNotice.value = null;
    storyNotice.value = null;
    debtSaleNotice.value = null;
    _watchEvent(null);
    _lastSaved = null;
    _startTicker(_interval);
    await save();
  }

  /// The scenario of a life nobody chose one for yet.
  String? get _firstScenario =>
      ref.read(welcomeEnabledProvider) ? null : classicScenarioId;

  /// Sets up the waiting life in scenario [id], or takes the choice back
  /// (null). Does nothing once the life has started, or while the scenario's
  /// level is closed.
  void chooseScenario(String? id) {
    if (_started || id != null && !_engine.isScenarioOpen(state, id)) return;
    // Nothing happened in this life yet, so it passes on only what earlier
    // lives left: stars, goals and store purchases.
    state = _engine.withNewAchievements(
      _engine.nextLife(state, seed: state.rngSeed, scenario: id),
    );
  }

  void buyUpgrade(String id) {
    if (_engine.canBuyUpgrade(state, id)) {
      _apply(_engine.buyUpgrade(state, id));
    }
  }

  void buyItem(String id) {
    if (_engine.canBuyItem(state, id)) _apply(_engine.buyItem(state, id));
  }

  void buyVenture(String id) {
    if (_engine.canBuyVenture(state, id)) _apply(_engine.buyVenture(state, id));
  }

  void sellVenture(String id) {
    if (_engine.canSellVenture(state, id)) {
      _apply(_engine.sellVenture(state, id));
    }
  }

  void startProject(ProjectSize size) {
    if (_engine.canStartProject(state) &&
        _engine.projectSizes(state).contains(size)) {
      _apply(_engine.startProject(state, size));
    }
  }

  void makeDeal(DealRisk risk) {
    if (_engine.canMakeDeal(state)) _apply(_engine.makeDeal(state, risk));
  }

  /// Moves to place [id] for the rest of this life.
  void choosePlace(String id) {
    if (_engine.canChoosePlace(state) && !_engine.isPlaceBlocked(state, id)) {
      _apply(_engine.choosePlace(state, id));
    }
  }

  /// Answers the waiting life event, and says how it turned out: the
  /// outcome and the money it brought. Null if nothing was waiting.
  (EventOutcome, Money)? answerEvent(int index, {bool late = false}) {
    final event = _engine.pendingEvent(state);
    if (event == null || state.isOver) return null;
    final choice = event.choices[index];
    if (!_engine.canChoose(state, choice)) return null;
    final outcome = _engine.eventOutcome(state, choice);
    final money = _engine.outcomeMoney(state, outcome);
    _apply(_engine.answerEvent(state, index, late: late));
    return (outcome, money);
  }

  /// Real seconds left to answer the waiting life event; null when nothing
  /// waits, or when it waits for as long as it takes.
  final ValueNotifier<int?> eventSecondsLeft = ValueNotifier(null);

  /// How an event turned out that ran out of time while its window was open.
  /// The window clears it.
  final ValueNotifier<(EventOutcome, Money)?> eventTimeUp = ValueNotifier(null);

  /// The event the clock runs for, and whether its window is open.
  String? _timedEvent;
  bool _answering = false;

  /// Gives a new event its full time.
  void _watchEvent(String? id) {
    if (id == _timedEvent) return;
    _timedEvent = id;
    final event = _engine.config.events.where((e) => e.id == id).firstOrNull;
    // With a single answer there is nothing to decide.
    eventSecondsLeft.value = event == null || event.choices.length < 2
        ? null
        : _engine.config.eventAnswerSeconds;
  }

  /// Runs [action], the window of a life event, with game time stopped. The
  /// time to answer goes on.
  Future<void> whileAnswering(Future<void> Function() action) async {
    _answering = true;
    try {
      await whilePaused(action);
    } finally {
      _answering = false;
      eventTimeUp.value = null;
    }
  }

  /// One second less to answer. The clock waits with the game, except in the
  /// event's own window. When time is up, the last free choice happens.
  void _eventBeat() {
    final left = eventSecondsLeft.value;
    if (left == null || _leftAt != null) return;
    if (!isRunning && !(_answering && _pauses == 1)) return;
    if (left > 1) {
      eventSecondsLeft.value = left - 1;
      return;
    }
    final event = _engine.pendingEvent(state);
    if (event == null) return;
    final child = _engine.eventChild(state);
    final result = answerEvent(event.lateChoice, late: true);
    if (result == null) return;
    if (_answering) {
      eventTimeUp.value = result;
    } else {
      storyNotice.value = StoryNews(
        StoryKind.event,
        tr('{title}: time is up', {'title': child.tell(event.title)}),
        child.tell(result.$1.text),
      );
    }
  }

  /// The player brings up having a child; the talk waits for an answer.
  void askForChild() {
    if (_engine.canAskForChild(state)) _apply(_engine.askForChild(state));
  }

  /// The player names child number [index].
  void nameChild(int index, String name) {
    if (index < state.story.children.length && Child.cleanName(name) != null) {
      _apply(_engine.nameChild(state, index, name));
    }
  }

  /// The player has the list of awards open, so none of them is new.
  void awardsSeen() {
    final count = state.achievements.length;
    if (state.story.awardsSeen == count) return;
    state = state.copyWith(story: state.story.copyWith(awardsSeen: count));
  }

  /// Ends the life by choice, with everything earned so far.
  void retire() {
    if (_engine.canRetire(state)) _apply(_engine.retire(state));
  }

  void doGig() {
    if (_engine.canDoGig(state)) _apply(_engine.doGig(state));
  }

  void skipGig() {
    if (_engine.canDoGig(state)) _apply(_engine.skipGig(state));
  }

  /// Buys an options contract on the market going [up] (or down).
  void buyOption(Money amount, {required bool up}) {
    final capped = amount > state.balance ? state.balance : amount;
    if (capped > _engine.tradeFee(capped) &&
        _engine.isInvestmentOpen(state, _engine.investmentById('options'))) {
      _apply(_engine.buyOption(state, capped, up: up));
    }
  }

  /// Sells the options contract at [index].
  void sellOption(int index) {
    if (index >= 0 && index < state.optionContracts.length) {
      _apply(_engine.sellOption(state, index));
    }
  }

  void learnSkill(String id) {
    if (_engine.canLearnSkill(state, id)) _apply(_engine.learnSkill(state, id));
  }

  /// The share of cash one tap on Invest puts in, as for the bank.
  Money get investShare => depositShare;

  /// Invests up to [amount] of cash in investment [id].
  void invest(String id, Money amount) {
    final capped = amount > state.balance ? state.balance : amount;
    if (_engine.canInvest(state, id, capped)) {
      _apply(_engine.invest(state, id, capped));
    }
  }

  /// Sells [percent] of investment [id].
  void sell(String id, int percent) {
    final holding = state.holdings[id];
    if (holding != null && holding.value > Money.zero) {
      _apply(_engine.sell(state, id, percent));
    }
  }

  /// Deposits up to [amount], limited to the cash on hand.
  void deposit(Money amount) {
    final capped = amount > state.balance ? state.balance : amount;
    if (capped > Money.zero && _engine.moneyTabsOpen(state)) {
      _apply(_engine.depositToBank(state, capped));
    }
  }

  /// The share of cash the Deposit button puts in the bank, at least a cent.
  Money get depositShare {
    final cents =
        state.balance.cents * _engine.config.depositSharePercent ~/ 100;
    return Money.cents(cents < 1 ? 1 : cents);
  }

  /// Puts [GameConfig.depositSharePercent] of the cash in the bank.
  void depositShareOfCash() => deposit(depositShare);

  /// Withdraws [GameConfig.depositSharePercent] of the deposit.
  void withdrawShare() {
    final cents =
        state.deposit.cents * _engine.config.depositSharePercent ~/ 100;
    final amount = Money.cents(cents < 1 ? state.deposit.cents : cents);
    if (amount > Money.zero) {
      _apply(_engine.withdrawFromBank(state, amount));
    }
  }

  /// Withdraws the whole deposit.
  void withdrawAll() {
    if (state.deposit > Money.zero) {
      _apply(_engine.withdrawFromBank(state, state.deposit));
    }
  }

  /// Gives the reward for a watched ad and saves at once.
  Future<void> grantAdReward(String id) async {
    if (_engine.adWaitMinutes(state, id) > 0) return;
    _apply(_engine.grantAdReward(state, id));
    await save();
  }

  /// Delivers a store purchase and saves at once, so it is never lost.
  Future<void> grantPurchase(String productId, String purchaseId) async {
    _apply(_engine.grantPurchase(state, productId, purchaseId));
    await save();
  }

  /// Advances the game by one tick. Called by the timer; public for tests.
  @visibleForTesting
  void tick() {
    DebtSale? sale;
    _apply(
      _engine.advance(
        state,
        _engine.config.gameMinutesPerTick,
        onDebtSale: (s) => sale = s,
      ),
    );
    if (sale != null && !state.isOver) debtSaleNotice.value = sale;
  }

  void _startTicker(Duration interval) {
    if (!_started || _pauses > 0 || stateOrNull?.isOver == true) return;
    _ticker ??= Timer.periodic(interval, (_) => tick());
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }
}

final gameControllerProvider = NotifierProvider<GameController, GameState>(
  GameController.new,
);
