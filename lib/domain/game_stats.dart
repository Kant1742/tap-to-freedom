import 'money.dart';

/// Lifetime numbers for the profile page. The engine updates them as the
/// game is played; nothing else depends on them except achievements.
final class GameStats {
  const GameStats({
    this.taps = 0,
    this.workEarned = Money.zero,
    this.gigs = 0,
    this.gigEarned = Money.zero,
    this.interestEarned = Money.zero,
    this.livingPaid = Money.zero,
    this.upgradeSpent = Money.zero,
    this.itemSpent = Money.zero,
    this.storeCash = Money.zero,
    this.peakBalance = Money.zero,
    this.investmentIncome = Money.zero,
    this.investmentGains = Money.zero,
    this.feesPaid = Money.zero,
    this.skillSpent = Money.zero,
    this.exhaustions = 0,
    this.boostSpent = Money.zero,
  });

  /// Times the player tapped to work.
  final int taps;

  /// Money earned by tapping.
  final Money workEarned;

  /// Gigs done, and what they paid.
  final int gigs;
  final Money gigEarned;

  /// Interest paid by the bank deposit.
  final Money interestEarned;

  /// Living costs paid.
  final Money livingPaid;

  /// Money spent on career upgrades and one-time purchases.
  final Money upgradeSpent;
  final Money itemSpent;

  /// Cash received from store purchases.
  final Money storeCash;

  /// The most cash ever held at once.
  final Money peakBalance;

  /// Dividends and bond interest received.
  final Money investmentIncome;

  /// Profit (or loss, if negative) from selling investments, defaults,
  /// crypto crashes and options.
  final Money investmentGains;

  /// Fees paid to buy and sell investments.
  final Money feesPaid;

  /// Money spent on skills.
  final Money skillSpent;

  /// Times energy ran out.
  final int exhaustions;

  /// Money spent on boosters (consumables, actions and upgrades).
  final Money boostSpent;

  GameStats copyWith({
    int? taps,
    Money? workEarned,
    int? gigs,
    Money? gigEarned,
    Money? interestEarned,
    Money? livingPaid,
    Money? upgradeSpent,
    Money? itemSpent,
    Money? storeCash,
    Money? peakBalance,
    Money? investmentIncome,
    Money? investmentGains,
    Money? feesPaid,
    Money? skillSpent,
    int? exhaustions,
    Money? boostSpent,
  }) => GameStats(
    taps: taps ?? this.taps,
    workEarned: workEarned ?? this.workEarned,
    gigs: gigs ?? this.gigs,
    gigEarned: gigEarned ?? this.gigEarned,
    interestEarned: interestEarned ?? this.interestEarned,
    livingPaid: livingPaid ?? this.livingPaid,
    upgradeSpent: upgradeSpent ?? this.upgradeSpent,
    itemSpent: itemSpent ?? this.itemSpent,
    storeCash: storeCash ?? this.storeCash,
    peakBalance: peakBalance ?? this.peakBalance,
    investmentIncome: investmentIncome ?? this.investmentIncome,
    investmentGains: investmentGains ?? this.investmentGains,
    feesPaid: feesPaid ?? this.feesPaid,
    skillSpent: skillSpent ?? this.skillSpent,
    exhaustions: exhaustions ?? this.exhaustions,
    boostSpent: boostSpent ?? this.boostSpent,
  );

  /// Raises [peakBalance] if [balance] is a new high.
  GameStats withBalance(Money balance) =>
      balance > peakBalance ? copyWith(peakBalance: balance) : this;

  @override
  bool operator ==(Object other) =>
      other is GameStats &&
      other.taps == taps &&
      other.workEarned == workEarned &&
      other.gigs == gigs &&
      other.gigEarned == gigEarned &&
      other.interestEarned == interestEarned &&
      other.livingPaid == livingPaid &&
      other.upgradeSpent == upgradeSpent &&
      other.itemSpent == itemSpent &&
      other.storeCash == storeCash &&
      other.peakBalance == peakBalance &&
      other.investmentIncome == investmentIncome &&
      other.investmentGains == investmentGains &&
      other.feesPaid == feesPaid &&
      other.skillSpent == skillSpent &&
      other.exhaustions == exhaustions &&
      other.boostSpent == boostSpent;

  @override
  int get hashCode => Object.hash(
    taps,
    workEarned,
    gigs,
    gigEarned,
    interestEarned,
    livingPaid,
    upgradeSpent,
    itemSpent,
    storeCash,
    peakBalance,
    investmentIncome,
    investmentGains,
    feesPaid,
    skillSpent,
    exhaustions,
    boostSpent,
  );
}
