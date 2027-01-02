import 'economy.dart';
import 'game_stats.dart';
import 'investment.dart';
import 'life.dart';
import 'life_event.dart';
import 'money.dart';
import 'story_state.dart';
import 'visit.dart';

/// A complete snapshot of one game. Immutable: the engine returns a new state
/// for every change.
final class GameState {
  const GameState({
    required this.balance,
    required this.deposit,
    this.upgradeLevels = const {},
    required this.elapsedMinutes,
    this.interestRemainder = 0,
    this.spendingRemainder = 0,
    this.items = const {},
    this.lastGigMinute,
    this.achievements = const {},
    this.perks = const {},
    this.grantedPurchases = const {},
    this.stats = const GameStats(),
    this.skills = const {},
    this.holdings = const {},
    this.optionContracts = const [],
    this.rngSeed = 1,
    this.cryptoYear = -1,
    this.cryptoYearBp = 0,
    this.economy = const Economy(),
    this.lastSeenMs,
    this.wealthMilestones = 0,
    this.gigMultiplier = 10,
    this.returns = const {},
    this.boostUntilMinute = 0,
    this.adsWatched = const {},
    this.giftedRole = -1,
    this.life = const LifeState(),
    this.story = const StoryState(),
    this.visit = const Visit(),
  });

  /// Cash on hand. Negative means the player is in debt.
  final Money balance;

  /// Money in the bank deposit, which earns interest.
  final Money deposit;

  /// Levels bought of each upgrade, by upgrade id. Missing means 0.
  final Map<String, int> upgradeLevels;

  int upgradeLevel(String id) => upgradeLevels[id] ?? 0;

  /// Total upgrades bought, which sets the career level.
  int get upgradesBought => upgradeLevels.values.fold(0, (a, b) => a + b);

  /// In-game minutes since the game started.
  final int elapsedMinutes;

  /// Fractions of a cent of interest not yet paid out, so tiny amounts are
  /// never lost to rounding. Internal to the engine.
  final int interestRemainder;

  /// Fractions of a cent of living costs not yet charged. Internal to the
  /// engine.
  final int spendingRemainder;

  /// One-time items owned, by id.
  final Set<String> items;

  /// When the last gig was done, in game minutes; null if never.
  final int? lastGigMinute;

  /// Achievements reached, by id.
  final Set<String> achievements;

  /// Lasting bonuses bought in the store, by id.
  final Set<String> perks;

  /// Store purchases already delivered, so none is granted twice.
  final Set<String> grantedPurchases;

  final GameStats stats;

  /// Skill levels learned, by skill id. Missing means 0.
  final Map<String, int> skills;

  int skillLevel(String id) => skills[id] ?? 0;

  /// Money in each investment, by investment id.
  final Map<String, Holding> holdings;

  /// Options contracts that have not ended yet.
  final List<OptionContract> optionContracts;

  /// Seed of the random numbers that move the markets.
  final int rngSeed;

  /// The game year (from 0) crypto's yearly trend was chosen for, and that
  /// trend as a yearly return in basis points. Internal to the engine.
  final int cryptoYear;
  final int cryptoYearBp;

  /// Markets, inflation and price history.
  final Economy economy;

  /// When the game was last saved, in real milliseconds since 1970, for
  /// the bank interest earned while the app is closed. Null if unknown.
  final int? lastSeenMs;

  /// How many net worth milestones have raised living costs so far.
  final int wealthMilestones;

  /// What the next gig pays, in taps of work.
  final int gigMultiplier;

  /// Payouts and sale profits of each investment (and the bank), by id.
  final Map<String, InvestmentReturns> returns;

  InvestmentReturns returnsOf(String id) =>
      returns[id] ?? const InvestmentReturns();

  /// Tap income is doubled until this game minute ("In the zone").
  final int boostUntilMinute;

  /// When each ad reward was last collected, in game minutes, by id.
  final Map<String, int> adsWatched;

  /// The role (index on the ladder) the Boss's cousin promoted the player
  /// out of, or -1 if none.
  final int giftedRole;

  /// Energy, happiness, health and life choices.
  final LifeState life;

  /// Team, businesses, projects, family and events.
  final StoryState story;

  /// The stretch of play that goes on now.
  final Visit visit;

  /// Everything this life has earned; what was bought in the store is not
  /// earned.
  Money get earned =>
      stats.workEarned +
      stats.gigEarned +
      stats.interestEarned +
      stats.investmentIncome +
      story.teamEarned +
      story.businessEarned +
      story.projectEarned;

  /// Whether the life is over: health ran out, the player retired, did not
  /// come back from the front, went to prison for debt, or missed the
  /// scenario's goal.
  bool get isOver =>
      life.health <= 0 ||
      story.retired ||
      story.flags.any(endingFlags.contains);

  static const Object _keep = Object();

  GameState copyWith({
    Money? balance,
    Money? deposit,
    Map<String, int>? upgradeLevels,
    int? elapsedMinutes,
    int? interestRemainder,
    int? spendingRemainder,
    Set<String>? items,
    Object? lastGigMinute = _keep,
    Set<String>? achievements,
    Set<String>? perks,
    Set<String>? grantedPurchases,
    GameStats? stats,
    Map<String, int>? skills,
    Map<String, Holding>? holdings,
    List<OptionContract>? optionContracts,
    int? rngSeed,
    int? cryptoYear,
    int? cryptoYearBp,
    Economy? economy,
    Object? lastSeenMs = _keep,
    int? wealthMilestones,
    int? gigMultiplier,
    Map<String, InvestmentReturns>? returns,
    int? boostUntilMinute,
    Map<String, int>? adsWatched,
    int? giftedRole,
    LifeState? life,
    StoryState? story,
    Visit? visit,
  }) {
    return GameState(
      balance: balance ?? this.balance,
      deposit: deposit ?? this.deposit,
      upgradeLevels: upgradeLevels != null
          ? Map.unmodifiable(upgradeLevels)
          : this.upgradeLevels,
      elapsedMinutes: elapsedMinutes ?? this.elapsedMinutes,
      interestRemainder: interestRemainder ?? this.interestRemainder,
      spendingRemainder: spendingRemainder ?? this.spendingRemainder,
      items: items != null ? Set.unmodifiable(items) : this.items,
      lastGigMinute: identical(lastGigMinute, _keep)
          ? this.lastGigMinute
          : lastGigMinute as int?,
      achievements: achievements != null
          ? Set.unmodifiable(achievements)
          : this.achievements,
      perks: perks != null ? Set.unmodifiable(perks) : this.perks,
      grantedPurchases: grantedPurchases != null
          ? Set.unmodifiable(grantedPurchases)
          : this.grantedPurchases,
      stats: stats ?? this.stats,
      skills: skills != null ? Map.unmodifiable(skills) : this.skills,
      holdings: holdings != null ? Map.unmodifiable(holdings) : this.holdings,
      optionContracts: optionContracts != null
          ? List.unmodifiable(optionContracts)
          : this.optionContracts,
      rngSeed: rngSeed ?? this.rngSeed,
      cryptoYear: cryptoYear ?? this.cryptoYear,
      cryptoYearBp: cryptoYearBp ?? this.cryptoYearBp,
      economy: economy ?? this.economy,
      lastSeenMs: identical(lastSeenMs, _keep)
          ? this.lastSeenMs
          : lastSeenMs as int?,
      wealthMilestones: wealthMilestones ?? this.wealthMilestones,
      gigMultiplier: gigMultiplier ?? this.gigMultiplier,
      returns: returns != null ? Map.unmodifiable(returns) : this.returns,
      boostUntilMinute: boostUntilMinute ?? this.boostUntilMinute,
      adsWatched: adsWatched != null
          ? Map.unmodifiable(adsWatched)
          : this.adsWatched,
      giftedRole: giftedRole ?? this.giftedRole,
      life: life ?? this.life,
      story: story ?? this.story,
      visit: visit ?? this.visit,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is GameState &&
      other.balance == balance &&
      other.deposit == deposit &&
      _sameLevels(other.upgradeLevels, upgradeLevels) &&
      other.elapsedMinutes == elapsedMinutes &&
      other.interestRemainder == interestRemainder &&
      other.spendingRemainder == spendingRemainder &&
      _sameSet(other.items, items) &&
      other.lastGigMinute == lastGigMinute &&
      _sameSet(other.achievements, achievements) &&
      _sameSet(other.perks, perks) &&
      _sameSet(other.grantedPurchases, grantedPurchases) &&
      other.stats == stats &&
      _sameLevels(other.skills, skills) &&
      _sameHoldings(other.holdings, holdings) &&
      _sameList(other.optionContracts, optionContracts) &&
      other.rngSeed == rngSeed &&
      other.cryptoYear == cryptoYear &&
      other.cryptoYearBp == cryptoYearBp &&
      other.lastSeenMs == lastSeenMs &&
      other.economy == economy &&
      other.wealthMilestones == wealthMilestones &&
      other.gigMultiplier == gigMultiplier &&
      _sameReturns(other.returns, returns) &&
      other.boostUntilMinute == boostUntilMinute &&
      _sameLevels(other.adsWatched, adsWatched) &&
      other.giftedRole == giftedRole &&
      other.life == life &&
      other.story == story &&
      other.visit == visit;

  @override
  int get hashCode => Object.hash(
    balance,
    deposit,
    Object.hashAllUnordered(
      upgradeLevels.entries
          .where((e) => e.value != 0)
          .map((e) => Object.hash(e.key, e.value)),
    ),
    elapsedMinutes,
    interestRemainder,
    spendingRemainder,
    Object.hashAllUnordered(items),
    lastGigMinute,
    Object.hashAllUnordered(achievements),
    Object.hashAllUnordered(perks),
    Object.hashAllUnordered(grantedPurchases),
    stats,
    Object.hashAllUnordered(
      skills.entries
          .where((e) => e.value != 0)
          .map((e) => Object.hash(e.key, e.value)),
    ),
    Object.hashAllUnordered(
      holdings.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    Object.hashAll(optionContracts),
    rngSeed,
    cryptoYear,
    cryptoYearBp,
    Object.hash(
      economy,
      lastSeenMs,
      wealthMilestones,
      gigMultiplier,
      boostUntilMinute,
      giftedRole,
      life,
      story,
      visit,
      Object.hashAllUnordered(
        adsWatched.entries.map((e) => Object.hash(e.key, e.value)),
      ),
    ),
    Object.hashAllUnordered(
      returns.entries.map((e) => Object.hash(e.key, e.value)),
    ),
  );

  static bool _sameReturns(
    Map<String, InvestmentReturns> a,
    Map<String, InvestmentReturns> b,
  ) => a.length == b.length && a.entries.every((e) => b[e.key] == e.value);

  static bool _sameLevels(Map<String, int> a, Map<String, int> b) {
    final keys = {...a.keys, ...b.keys};
    return keys.every((k) => (a[k] ?? 0) == (b[k] ?? 0));
  }

  static bool _sameHoldings(Map<String, Holding> a, Map<String, Holding> b) =>
      a.length == b.length && a.keys.every((k) => a[k] == b[k]);

  static bool _sameList(List<OptionContract> a, List<OptionContract> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static bool _sameSet(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);
}
