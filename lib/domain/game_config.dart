import 'money.dart';
import 'booster.dart';
import 'conditions.dart';
import 'investment.dart';
import 'life.dart';
import 'family_events.dart';
import 'later_events.dart';
import 'life_event.dart';
import 'one_time_item.dart';
import 'place.dart';
import 'scenario.dart';
import 'skill.dart';
import 'upgrade.dart';
import 'venture.dart';

/// Balance numbers for the game. Kept in one place so tuning the game never
/// means hunting through the engine.
final class GameConfig {
  const GameConfig({
    this.gameMinutesPerTick = 360,
    this.startingAgeYears = 18,
    this.ageCurve = const [(1800, 18), (7200, 49)],
    this.oldAge = 67,
    this.startingBalance = const Money.dollars(100),
    this.baseRatePerClick = const Money.dollars(3),
    this.upgrades = defaultUpgrades,
    this.lifeOptions = defaultLifeOptions,
    this.freeLivingDays = 75,
    this.halfLivingDays = 180,
    this.bankRateBelowInflationBp = 100,
    this.bankRateMinBp = 50,
    this.awayMaxRealSeconds = 3 * 60 * 60,
    this.newVisitRealSeconds = 60 * 60,
    this.awayMinutesPerSecond = 60,
    this.marketWiggleBp = 600,
    this.items = defaultItems,
    this.gigCooldownDays = 90,
    this.gigSkipDays = 15,
    this.gigMinMultiplier = 4,
    this.gigMaxMultiplier = 100,
    this.wealthMilestones = defaultWealthMilestones,
    this.minGigPay = const Money.dollars(60),
    this.depositSharePercent = 10,
    this.lifestyleCreepPercents = const [70, 40, 5, 5, 5, 5],
    this.itemPriceGrowthPercent = 300,
    this.moneyTabsRole = 2,
    this.moneyTabsLevel = 8,
    this.skills = defaultSkills,
    this.investments = defaultInvestments,
    this.tradeFeeBp = 10,
    this.dividendsPerYear = 2,
    this.bondRatePerSkillBp = 10,
    this.bondDefaultChanceBp = 300,
    this.bondDefaultCutPerSkillBp = 25,
    this.bondDefaultLossPercent = 40,
    this.cryptoGoodYearPercent = 25,
    this.cryptoGoodYearPerSkillPercent = 1,
    this.cryptoZeroChanceBp = 500,
    this.cryptoZeroCutPerSkillBp = 30,
    this.cryptoDailyVolatilityBp = 6000,
    this.optionDays = 30,
    this.optionMaxPayout = 5,
    this.optionImpliedVolatilityBp = 2000,
    this.optionSpreadPercent = 3,
    this.focusPercentPerLevel = 5,
    this.frugalityPercentPerLevel = 3,
    this.negotiationPercentPerLevel = 10,
    this.zoneTicks = 30,
    this.adCooldownTicks = 5 * 60,
    this.luckyCoinTaps = 500,
    this.bossCousinPercent = 50,
    this.maxEnergy = 100,
    this.energyRefillPerDay = 8,
    this.lowHappiness = 30,
    this.highHappiness = 70,
    this.lowHappinessRefillPercent = 50,
    this.lowHappinessTapPercent = 80,
    this.highHappinessTapPercent = 110,
    this.tiredTapPercent = 50,
    this.goodDayHappiness = lifePoint * 2 ~/ 60,
    this.debtHappiness = lifePoint * 5 ~/ 60,
    this.exhaustionHappiness = lifePoint * 3 ~/ 60,
    this.exhaustionsCountedPerDay = 1,
    this.healthDeclinePerYear = const [(50, 5), (65, 20), (75, 60), (999, 150)],
    this.healthWarning = 30,
    this.exhaustionHealth = 0,
    this.unhappyHealthPercent = 150,
    this.debtHealthPercent = 200,
    this.debtPrisonDays = 60,
    this.debtWarningDays = 10,
    this.debtFinePercent = 15,
    this.startingLoanExtraDays = 120,
    this.holidayEveryDays = 180,
    this.boosters = defaultBoosters,
    this.happinessDriftBp = 33,
    this.boosterHealthCapPercent = 50,
    this.napRefillTimes = 5,
    this.machineCoffeePrice = const Money.dollars(4),
    this.homeGymEnergy = 15,
    this.ventures = defaultVentures,
    this.ventureResalePercent = 80,
    this.buyBackPercent = 300,
    this.taxPercentPerLevel = 3,
    this.teamAloneDays = 30,
    this.partnerHappiness = lifePoint ~/ 60,
    this.kidsHappiness = lifePoint ~/ 80,
    this.kidsHappinessPercent = const [100, 150, 175, 190, 200],
    this.kidsCostPerDay = const Money.dollars(14),
    this.moveOutAge = 20,
    this.siblingsTalkFrom = 4,
    this.dealTaps = 1000,
    this.dealDays = 200,
    this.events = const [
      ...defaultEvents,
      ...laterEvents,
      ...familyEvents,
      ...hardTimesEvents,
    ],
    this.firstEventDay = 60,
    this.eventEveryDays = const [110, 130, 150, 180, 170, 170, 170],
    this.eventRepeatGap = 14,
    this.leastEventRepeatGap = 5,
    this.oftenEventWeight = 20,
    this.eventAnswerSeconds = 120,
    this.retireAge = 50,
    this.retireAnywayAge = 65,
    this.tapPercentPerStar = 2,
    this.cashPerStar = const Money.dollars(20),
    this.maxLegacyStars = 25,
    this.scenarios = defaultScenarios,
    this.places = defaultPlaces,
    this.placeDay = 75,
  });

  /// In-game minutes that pass on each real-time tick (one tick per second).
  final int gameMinutesPerTick;

  /// The character's age and cash when a new game starts, unless its
  /// scenario says otherwise.
  final int startingAgeYears;

  /// How a life passes: after so many game days (4 seconds each), so many
  /// years older. The young years, full of new things, go by faster: 36 after
  /// two hours, [oldAge] after eight. In between and beyond in a straight
  /// line; empty for a year every 365 days.
  final List<(int, int)> ageCurve;

  /// The age every life reaches at the end of [ageCurve]. One that starts
  /// later gets there at the same time, so it ages slower.
  final int oldAge;

  final Money startingBalance;

  /// Money earned per click before any upgrades.
  final Money baseRatePerClick;

  /// What the player can buy to earn more per click.
  final List<UpgradeSpec> upgrades;

  /// Life choices (housing, food, health care, holidays), whose daily costs
  /// are the cost of living, charged continuously over each in-game day.
  final List<LifeOptionSpec> lifeOptions;

  /// Days at the start of a game when living costs are already paid, and
  /// the day until which the parents still pay half of them.
  final int freeLivingDays;
  final int halfLivingDays;

  /// The bank pays this much less than the year's inflation, but never
  /// less than [bankRateMinBp].
  final int bankRateBelowInflationBp;
  final int bankRateMinBp;

  /// Longest real time the bank earns interest while the app is closed.
  final int awayMaxRealSeconds;

  /// A break this long in real time ends the visit: the player is welcomed
  /// back after it.
  final int newVisitRealSeconds;

  /// Game minutes that pass for the bank per real second with the app
  /// closed: slower than while playing, so staying away never beats it.
  final int awayMinutesPerSecond;

  /// Extra day-to-day swings of the stock market on top of the real
  /// monthly moves, yearly, in basis points.
  final int marketWiggleBp;

  /// One-time purchases.
  final List<OneTimeItemSpec> items;

  /// Days until the next offer after doing a gig, and after skipping one.
  final int gigCooldownDays;
  final int gigSkipDays;

  /// Each gig pays a random number of taps of work, from the smallest to
  /// the biggest multiplier; big ones are rare.
  final int gigMinMultiplier;
  final int gigMaxMultiplier;

  /// Net worth milestones and how much each raises living costs, in
  /// percent, when first reached.
  final List<(Money, int)> wealthMilestones;
  final Money minGigPay;

  /// Share of cash the "Deposit" button puts in the bank, in percent.
  final int depositSharePercent;

  /// How much living costs rise with each promotion to a new role, in
  /// percent, first promotion first. Rises add up: two promotions mean
  /// 1.7 x 1.4. Steep at first, when only working pays the bills, then
  /// gentle: an active player should be financially free in about 2 hours.
  final List<int> lifestyleCreepPercents;

  /// Each one-time item bought multiplies the price of the others by this
  /// percentage (300 = triple).
  final int itemPriceGrowthPercent;

  final List<SkillSpec> skills;

  /// The career level that opens the Money and Skills tabs: level
  /// [moneyTabsLevel] of role [moneyTabsRole]. Middle-08 comes after about
  /// 9 minutes of play; `pacing_test.dart` guards it.
  final int moneyTabsRole;
  final int moneyTabsLevel;
  final List<InvestmentSpec> investments;

  /// Fee for buying and for selling an investment (10 = 0.1%).
  final int tradeFeeBp;

  /// Dividends are paid this many times a year, on random days.
  final int dividendsPerYear;

  /// Bonds pay the real year's 10-year bond rate plus this much per Bonds
  /// skill level, and may default: yearly chance (cut by each level) and
  /// the share of value lost.
  final int bondRatePerSkillBp;
  final int bondDefaultChanceBp;
  final int bondDefaultCutPerSkillBp;
  final int bondDefaultLossPercent;

  /// Crypto: chance a year is a good one (up 50% to 300%; otherwise down
  /// 60% to up 3%), yearly chance of going to zero, and daily noise.
  final int cryptoGoodYearPercent;
  final int cryptoGoodYearPerSkillPercent;
  final int cryptoZeroChanceBp;
  final int cryptoZeroCutPerSkillBp;
  final int cryptoDailyVolatilityBp;

  /// Options: contract length in game days, the most a contract can pay
  /// (times the stake), the market swings used to price contracts, and
  /// how much below fair value a contract is worth right after buying.
  final int optionDays;
  final int optionMaxPayout;
  final int optionImpliedVolatilityBp;
  final int optionSpreadPercent;

  /// Life skills, per level.
  final int focusPercentPerLevel;
  final int frugalityPercentPerLevel;
  final int negotiationPercentPerLevel;

  /// How long "In the zone" doubles tap income, and how long until an ad
  /// reward can be collected again, in ticks (real seconds while playing).
  final int zoneTicks;
  final int adCooldownTicks;

  /// The Lucky coin pays this many taps, plus a day of passive income.
  final int luckyCoinTaps;

  /// Extra tap income from the Boss's cousin, in percent.
  final int bossCousinPercent;

  /// Energy: the most the player can have, in points, and how much comes
  /// back each game day (2 a second while playing). Each tap costs one point.
  final int maxEnergy;
  final int energyRefillPerDay;

  /// Happiness below [lowHappiness] slows energy refill and cuts tap
  /// income; above [highHappiness] it raises tap income (percentages).
  final int lowHappiness;
  final int highHappiness;
  final int lowHappinessRefillPercent;
  final int lowHappinessTapPercent;
  final int highHappinessTapPercent;

  /// What a tap still pays, and does for a project, with no energy left.
  final int tiredTapPercent;

  /// Daily happiness changes, in life points: a day that ended richer, a
  /// day that ended in debt, and each time energy ran out (counted up to
  /// [exhaustionsCountedPerDay] a day).
  final int goodDayHappiness;
  final int debtHappiness;
  final int exhaustionHappiness;
  final int exhaustionsCountedPerDay;

  /// Health lost each year by age: (up to this age, tenths of a point).
  final List<(int, int)> healthDeclinePerYear;

  /// Health, in points, below which the game warns the player once.
  final int healthWarning;

  /// Health lost each time energy runs out (counted like happiness), in
  /// life points. 0: running out of energy is a happiness matter, because
  /// an active player runs out nearly every hour.
  final int exhaustionHealth;

  /// How much faster health declines while unhappy or in debt, in percent.
  final int unhappyHealthPercent;
  final int debtHealthPercent;

  /// Days in debt that end in prison (60 are four minutes of play), and
  /// after how many the player is warned. A day without debt takes two back.
  final int debtPrisonDays;
  final int debtWarningDays;

  /// Fine on top of the debt when everything the player owns is sold to pay
  /// it back instead of going to prison, in percent of the debt.
  final int debtFinePercent;

  /// Extra days to pay back a loan the life starts with.
  final int startingLoanExtraDays;

  /// The holiday trip comes every this many days and refills energy.
  final int holidayEveryDays;

  /// Consumables, actions and upgrades for energy, happiness and health.
  final List<BoosterSpec> boosters;

  /// Each day happiness moves this share (in basis points) of the way
  /// to 50.
  final int happinessDriftBp;

  /// The most boosters together can slow health decline, in percent.
  final int boosterHealthCapPercent;

  /// How much faster energy refills during a nap.
  final int napRefillTimes;

  /// Coffee's price with a coffee machine, and the energy a gym session
  /// takes with a home gym (points).
  final Money machineCoffeePrice;
  final int homeGymEnergy;

  /// Team members, businesses and dreams, and what share of today's price
  /// selling a business brings.
  final List<VentureSpec> ventures;
  final int ventureResalePercent;

  /// What a business sold to the rival costs to buy back, in percent of
  /// its usual price.
  final int buyBackPercent;

  /// Extra business income per level of the Tax skill, in percent.
  final int taxPercentPerLevel;

  /// The team stops earning this many days after the player's last tap (two
  /// minutes of play), so living without work takes passive income.
  final int teamAloneDays;

  /// Happiness a day from a partner and from children, in life points, and
  /// what children at home cost before inflation and lifestyle.
  final int partnerHappiness;
  final int kidsHappiness;

  /// The joy of one to five children, next to that of one.
  final List<int> kidsHappinessPercent;
  final Money kidsCostPerDay;

  /// The age at which children no longer live at home.
  final int moveOutAge;

  /// The age from which children feel what happens to a brother or sister.
  final int siblingsTalkFrom;

  /// A deal's stake, in taps of work, and how long it takes.
  final int dealTaps;
  final int dealDays;

  /// Life events: the first day one can come, the days between them by
  /// role, and how many others come before one repeats.
  final List<LifeEventSpec> events;
  final int firstEventDay;
  final List<int> eventEveryDays;
  final int eventRepeatGap;

  /// How many others come before one repeats when nothing else can happen,
  /// such as in a life that cannot leave the house.
  final int leastEventRepeatGap;

  /// How much more likely an event is that should come often.
  final int oftenEventWeight;

  /// Real seconds the player has to answer a life event. After that the last
  /// free choice happens by itself.
  final int eventAnswerSeconds;

  /// The age from which the financially free, and everyone, can retire.
  final int retireAge;
  final int retireAnywayAge;

  /// What each star from earlier lives gives in a new one, and how many count:
  /// at most +50% per tap and $500. The player never sees the word "star",
  /// only "experience from past lives" and what it gives.
  final int tapPercentPerStar;
  final Money cashPerStar;
  final int maxLegacyStars;

  /// The ways to start a life, and their goals. The first is the usual one.
  final List<ScenarioSpec> scenarios;

  /// Places to live, and the day the player chooses one: after five minutes
  /// of play, when the parents stop paying all the bills.
  final List<PlaceSpec> places;
  final int placeDay;

  static const int minutesPerDay = 24 * 60;
  static const int daysPerYear = 365;
  static const int minutesPerYear = minutesPerDay * daysPerYear;
  static const int basisPointsPerUnit = 10000;
}

/// Lifestyle creep from wealth: +10% living costs at each milestone up to
/// $1M, +25% at each one after.
const List<(Money, int)> defaultWealthMilestones = [
  (Money.dollars(10000), 10),
  (Money.dollars(50000), 10),
  (Money.dollars(100000), 10),
  (Money.dollars(250000), 10),
  (Money.dollars(500000), 10),
  (Money.dollars(1000000), 10),
  (Money.dollars(2500000), 25),
  (Money.dollars(5000000), 25),
  (Money.dollars(10000000), 25),
  (Money.dollars(25000000), 25),
  (Money.dollars(50000000), 25),
  (Money.dollars(100000000), 25),
];
