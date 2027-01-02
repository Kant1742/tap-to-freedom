import '../domain/booster.dart';
import '../domain/economy.dart';
import '../domain/game_state.dart';
import '../domain/game_stats.dart';
import '../domain/market_data.dart';
import '../domain/investment.dart';
import '../domain/life.dart';
import '../domain/money.dart';
import '../domain/scenario.dart';
import '../domain/child.dart';
import '../domain/story_state.dart';
import '../domain/venture.dart';
import '../domain/visit.dart';

/// Converts [GameState] to and from the JSON stored in a save slot.
///
/// The format carries its own version. When the game state changes shape,
/// bump [currentVersion] and add an upgrade step in [decode], so old saves
/// keep loading.
abstract final class SaveCodec {
  static const int currentVersion = 13;

  /// The first format of the game's current rules (time, prices and career
  /// ladder). Lives saved before it cannot go on: their money and age mean
  /// something else now.
  static const int firstVersionWithCurrentRules = 10;

  /// Whether [json] is a life played under older rules.
  static bool isFromOldRules(Map<String, Object?> json) {
    final version = json['v'];
    return version is int && version < firstVersionWithCurrentRules;
  }

  static Map<String, Object?> encode(GameState state) => {
    'v': currentVersion,
    'balanceCents': state.balance.cents,
    'depositCents': state.deposit.cents,
    'upgrades': {
      for (final e in state.upgradeLevels.entries)
        if (e.value != 0) e.key: e.value,
    },
    'elapsedMinutes': state.elapsedMinutes,
    'interestRemainder': state.interestRemainder,
    'spendingRemainder': state.spendingRemainder,
    'items': state.items.toList()..sort(),
    'lastGigMinute': state.lastGigMinute,
    'achievements': state.achievements.toList(),
    'perks': state.perks.toList()..sort(),
    'grantedPurchases': state.grantedPurchases.toList()..sort(),
    'skills': {
      for (final e in state.skills.entries)
        if (e.value != 0) e.key: e.value,
    },
    'holdings': {
      for (final e in state.holdings.entries)
        e.key: {
          'valueCents': e.value.value.cents,
          'investedCents': e.value.invested.cents,
        },
    },
    'options': [
      for (final c in state.optionContracts)
        {
          'stakeCents': c.stake.cents,
          'expiresMinute': c.expiresMinute,
          'up': c.up,
          'startPrice': c.startPrice,
          'payoutFactor': c.payoutFactor,
        },
    ],
    'rngSeed': state.rngSeed,
    'cryptoYear': state.cryptoYear,
    'cryptoYearBp': state.cryptoYearBp,
    'lastSeenMs': state.lastSeenMs,
    'economy': _encodeEconomy(state.economy),
    'wealthMilestones': state.wealthMilestones,
    'gigMultiplier': state.gigMultiplier,
    'boostUntilMinute': state.boostUntilMinute,
    'adsWatched': state.adsWatched,
    'giftedRole': state.giftedRole,
    'life': {
      'energy': state.life.energy,
      'happiness': state.life.happiness,
      'health': state.life.health,
      'choices': state.life.choices,
      'exhaustionsToday': state.life.exhaustionsToday,
      'dayStartWorthCents': state.life.dayStartWorthCents,
      'happyDays': state.life.happyDays,
      'freeDays': state.life.freeDays,
      'debtFreeDays': state.life.debtFreeDays,
      'debtDays': state.life.debtDays,
      'happinessTrend': state.life.happinessTrend,
      'boosterUses': state.life.boosterUses,
      'boosterBuys': state.life.boosterBuys,
      'effects': [
        for (final e in state.life.effects)
          {'kind': e.kind.name, 'percent': e.percent, 'until': e.untilMinute},
      ],
      'upgrades': state.life.upgrades.toList()..sort(),
      'upgradesOff': state.life.upgradesOff.toList()..sort(),
      'napUntil': state.life.napUntilMinute,
    },
    'story': _encodeStory(state.story),
    'visitNumber': state.visit.number,
    'visitEarnedBeforeCents': state.visit.earnedBefore?.cents,
    'returns': {
      for (final e in state.returns.entries)
        e.key: {
          'paidOutCents': e.value.paidOut.cents,
          'realizedCents': e.value.realized.cents,
        },
    },
    'stats': {
      'taps': state.stats.taps,
      'workEarned': state.stats.workEarned.cents,
      'gigs': state.stats.gigs,
      'gigEarned': state.stats.gigEarned.cents,
      'interestEarned': state.stats.interestEarned.cents,
      'livingPaid': state.stats.livingPaid.cents,
      'upgradeSpent': state.stats.upgradeSpent.cents,
      'itemSpent': state.stats.itemSpent.cents,
      'storeCash': state.stats.storeCash.cents,
      'peakBalance': state.stats.peakBalance.cents,
      'investmentIncome': state.stats.investmentIncome.cents,
      'investmentGains': state.stats.investmentGains.cents,
      'feesPaid': state.stats.feesPaid.cents,
      'skillSpent': state.stats.skillSpent.cents,
      'exhaustions': state.stats.exhaustions,
      'boostSpent': state.stats.boostSpent.cents,
    },
  };

  /// Throws [FormatException] if the data is not a valid save.
  static GameState decode(Map<String, Object?> json) {
    final version = json['v'];
    if (version is! int) {
      throw const FormatException('Save has no version.');
    }
    if (version > currentVersion) {
      throw FormatException('Save is from a newer app (format $version).');
    }
    if (version < 1) {
      throw FormatException('Unknown save format $version.');
    }
    final Map<String, Object?> upgrades;
    if (version == 1) {
      // Format 1 had a single kind of upgrade: training courses.
      upgrades = {'course': _int(json, 'coursesTaken')};
    } else {
      final raw = json['upgrades'];
      if (raw is! Map<String, Object?>) {
        throw const FormatException('Save field "upgrades" is missing.');
      }
      upgrades = raw;
    }
    final levels = <String, int>{};
    for (final MapEntry(:key, :value) in upgrades.entries) {
      if (value is! int || value < 0) {
        throw FormatException('Upgrade "$key" has an invalid level.');
      }
      if (value > 0) levels[key] = value;
    }

    final economy = version < 5 ? const Economy() : _economy(json);
    final state = GameState(
      balance: Money.cents(_int(json, 'balanceCents')),
      deposit: Money.cents(_int(json, 'depositCents')),
      upgradeLevels: Map.unmodifiable(levels),
      elapsedMinutes: _int(json, 'elapsedMinutes'),
      interestRemainder: _int(json, 'interestRemainder'),
      spendingRemainder: _int(json, 'spendingRemainder'),
      // Format 3 added items, gigs, achievements, the store and stats.
      items: version < 3 ? const {} : _strings(json, 'items'),
      lastGigMinute: version < 3 ? null : _optionalInt(json, 'lastGigMinute'),
      achievements: version < 3 ? const {} : _strings(json, 'achievements'),
      perks: version < 3 ? const {} : _strings(json, 'perks'),
      grantedPurchases: version < 3
          ? const {}
          : _strings(json, 'grantedPurchases'),
      stats: version < 3 ? const GameStats() : _stats(json, version),
      // Format 4 added skills and investments.
      skills: version < 4 ? const {} : _levels(json, 'skills'),
      holdings: version < 4 ? const {} : _holdings(json),
      optionContracts: version < 4
          ? const []
          : _options(json, version, economy.marketPrice('etf')),
      rngSeed: version < 4 ? 1 : _int(json, 'rngSeed'),
      cryptoYear: version < 4 ? -1 : _int(json, 'cryptoYear'),
      cryptoYearBp: version < 4 ? 0 : _int(json, 'cryptoYearBp'),
      // Format 5 added real market history, inflation and the time away.
      lastSeenMs: version < 5 ? null : _optionalInt(json, 'lastSeenMs'),
      economy: economy,
      // Format 6 added wealth milestones, gig offers and returns.
      wealthMilestones: version < 6 ? 0 : _int(json, 'wealthMilestones'),
      gigMultiplier: version < 6 ? 10 : _int(json, 'gigMultiplier'),
      returns: version < 6 ? const {} : _returns(json),
      // Format 7 added ad rewards and the Boss's cousin.
      boostUntilMinute: version < 7 ? 0 : _int(json, 'boostUntilMinute'),
      adsWatched: version < 7 ? const {} : _minutes(json, 'adsWatched'),
      giftedRole: version < 7 ? -1 : _int(json, 'giftedRole'),
      // Format 8 added energy, happiness, health and life choices. Older
      // games start them fresh.
      life: version < 8
          ? LifeState(dayStartWorthCents: _int(json, 'balanceCents'))
          : _life(json, version),
      // Format 11 added the team, businesses, projects and events.
      story: version < 11 ? const StoryState() : _story(json, version),
      // Optional in every format: only the welcome-back window reads it.
      visit: _visit(json),
    );
    if (state.deposit.isNegative ||
        state.elapsedMinutes < 0 ||
        state.interestRemainder < 0 ||
        state.spendingRemainder < 0 ||
        state.holdings.values.any(
          (h) => h.value.isNegative || h.invested.isNegative,
        ) ||
        state.optionContracts.any(
          (c) => c.stake.isNegative || c.startPrice < 1 || c.payoutFactor < 0,
        ) ||
        state.wealthMilestones < 0 ||
        state.gigMultiplier < 1 ||
        state.boostUntilMinute < 0 ||
        state.giftedRole < -1 ||
        !_inRange(state.life.energy, 200) ||
        !_inRange(state.life.happiness, 100) ||
        !_inRange(state.life.health, 100) ||
        state.life.exhaustionsToday < 0 ||
        state.life.happyDays < 0 ||
        state.life.freeDays < 0 ||
        state.life.debtFreeDays < 0 ||
        state.stats.exhaustions < 0 ||
        state.life.napUntilMinute < 0 ||
        state.life.effects.any((e) => e.percent < 0 || e.untilMinute < 0)) {
      throw const FormatException('Save contains impossible values.');
    }
    return state;
  }

  static Visit _visit(Map<String, Object?> json) {
    final earned = _optionalInt(json, 'visitEarnedBeforeCents');
    return Visit(
      number: _optionalInt(json, 'visitNumber') ?? 0,
      earnedBefore: earned == null ? null : Money.cents(earned),
    );
  }

  static Map<String, Object?> _encodeStory(StoryState s) => {
    'ventures': s.ventures.toList()..sort(),
    'flags': s.flags.toList()..sort(),
    'project': switch (s.project) {
      null => null,
      final p => {
        'size': p.size.name,
        'role': p.roleIndex,
        'workLeft': p.workLeft,
        'payCents': p.pay.cents,
        'until': p.untilMinute,
      },
    },
    'deal': switch (s.deal) {
      null => null,
      final d => {
        'risk': d.risk.name,
        'stakeCents': d.stake.cents,
        'until': d.untilMinute,
      },
    },
    'pendingEvent': s.pendingEvent,
    'nextEvent': s.nextEventMinute,
    'eventLog': s.eventLog,
    'projectsDone': s.projectsDone,
    'dealsWon': s.dealsWon,
    'dealsLost': s.dealsLost,
    'teamEarned': s.teamEarned.cents,
    'businessEarned': s.businessEarned.cents,
    'projectEarned': s.projectEarned.cents,
    'dealProfit': s.dealProfit.cents,
    'ventureSpent': s.ventureSpent.cents,
    'eventMoney': s.eventMoney.cents,
    'legacyStars': s.legacyStars,
    'awardsSeen': s.awardsSeen,
    'retired': s.retired,
    'scenario': s.scenario,
    'goalStatus': s.goalStatus.name,
    'goalDays': s.goalDays,
    'goalsReached': s.goalsReached.toList()..sort(),
    'place': s.place,
    'lastWork': s.lastWorkMinute,
    'answers': [
      for (final a in s.answers)
        {
          'event': a.event,
          'choice': a.choice,
          'outcome': a.outcome,
          'minute': a.minute,
          'child': a.child,
        },
    ],
    'memories': {
      for (final MapEntry(:key, :value) in s.memories.entries)
        key: {'minute': value.minute, 'times': value.times},
    },
    'soldToRival': s.soldToRival,
    'years': [
      for (final y in s.years)
        {'age': y.age, 'role': y.role, 'worthCents': y.worthCents},
    ],
    'boughtAt': s.boughtAt,
    'children': [
      for (final c in s.children)
        {'name': c.name, 'girl': c.isGirl, 'born': c.born, 'named': c.named},
    ],
    'eventChild': s.eventChild,
  };

  static StoryState _story(Map<String, Object?> json, int version) {
    final raw = json['story'];
    if (raw is! Map<String, Object?>) {
      throw const FormatException('Save field "story" is missing.');
    }
    final log = raw['eventLog'];
    final pending = raw['pendingEvent'];
    // Format 12 added scenarios and the place to live. Lives from before go
    // on as a fresh start, and choose where to live next.
    final scenario = version < 12 ? classicScenarioId : raw['scenario'];
    final place = version < 12 ? null : raw['place'];
    if (log is! List ||
        log.any((e) => e is! String) ||
        pending is! String? ||
        scenario is! String? ||
        place is! String? ||
        raw['soldToRival'] is! String? ||
        raw['retired'] is! bool) {
      throw const FormatException('Save field "story" is invalid.');
    }
    Money money(String key) => Money.cents(_int(raw, key));
    T byName<T extends Enum>(List<T> values, Object? name) => values.firstWhere(
      (v) => v.name == name,
      orElse: () => throw FormatException('Unknown name "$name".'),
    );
    final story = StoryState(
      ventures: _strings(raw, 'ventures'),
      flags: _strings(raw, 'flags'),
      project: switch (raw['project']) {
        null => null,
        final Map<String, Object?> p => Project(
          size: byName(ProjectSize.values, p['size']),
          roleIndex: _int(p, 'role'),
          workLeft: _int(p, 'workLeft'),
          pay: Money.cents(_int(p, 'payCents')),
          untilMinute: _int(p, 'until'),
        ),
        _ => throw const FormatException('The project is invalid.'),
      },
      deal: switch (raw['deal']) {
        null => null,
        final Map<String, Object?> d => Deal(
          risk: byName(DealRisk.values, d['risk']),
          stake: Money.cents(_int(d, 'stakeCents')),
          untilMinute: _int(d, 'until'),
        ),
        _ => throw const FormatException('The deal is invalid.'),
      },
      pendingEvent: pending,
      nextEventMinute: _int(raw, 'nextEvent'),
      eventLog: List.unmodifiable(log.cast<String>()),
      projectsDone: _int(raw, 'projectsDone'),
      dealsWon: _int(raw, 'dealsWon'),
      dealsLost: _int(raw, 'dealsLost'),
      teamEarned: money('teamEarned'),
      businessEarned: money('businessEarned'),
      projectEarned: money('projectEarned'),
      dealProfit: money('dealProfit'),
      ventureSpent: money('ventureSpent'),
      eventMoney: money('eventMoney'),
      legacyStars: _int(raw, 'legacyStars'),
      // Not in older saves.
      awardsSeen: raw.containsKey('awardsSeen') ? _int(raw, 'awardsSeen') : 0,
      retired: raw['retired'] == true,
      scenario: scenario,
      goalStatus: version < 12
          ? GoalStatus.open
          : byName(GoalStatus.values, raw['goalStatus']),
      goalDays: version < 12 ? 0 : _int(raw, 'goalDays'),
      goalsReached: version < 12 ? const {} : _strings(raw, 'goalsReached'),
      place: place,
      // Not in older saves: the player is about to work anyway.
      lastWorkMinute: raw.containsKey('lastWork')
          ? _int(raw, 'lastWork')
          : _int(json, 'elapsedMinutes'),
      // Not in older saves.
      answers: raw.containsKey('answers') ? _answers(raw) : const [],
      memories: raw.containsKey('memories') ? _memories(raw) : const {},
      soldToRival: raw['soldToRival'] as String?,
      years: raw.containsKey('years') ? _years(raw) : const [],
      boughtAt: raw.containsKey('boughtAt') ? _boughtAt(raw) : const {},
      children: raw.containsKey('children') ? _children(raw) : const [],
      eventChild: _optionalInt(raw, 'eventChild'),
    );
    if (story.nextEventMinute < 0 ||
        story.projectsDone < 0 ||
        story.legacyStars < 0 ||
        story.goalDays < 0 ||
        (story.eventChild ?? 0) < 0 ||
        (story.project?.workLeft ?? 1) < 1 ||
        (story.deal?.stake.isNegative ?? false)) {
      throw const FormatException('Save story has impossible values.');
    }
    return story;
  }

  static List<EventAnswer> _answers(Map<String, Object?> story) {
    final raw = story['answers'];
    if (raw is! List) {
      throw const FormatException('Save field "answers" is invalid.');
    }
    return List.unmodifiable([
      for (final a in raw)
        switch (a) {
          {'event': final String event} && final Map<String, Object?> m => (
            event: event,
            choice: _int(m, 'choice'),
            outcome: _int(m, 'outcome'),
            minute: _int(m, 'minute'),
            child: _optionalInt(m, 'child'),
          ),
          _ => throw const FormatException('An answer is invalid.'),
        },
    ]);
  }

  static List<YearNote> _years(Map<String, Object?> story) {
    final raw = story['years'];
    if (raw is! List) {
      throw const FormatException('Save field "years" is invalid.');
    }
    return List.unmodifiable([
      for (final y in raw)
        switch (y) {
          final Map<String, Object?> m => (
            age: _int(m, 'age'),
            role: _int(m, 'role'),
            worthCents: _int(m, 'worthCents'),
          ),
          _ => throw const FormatException('A year is invalid.'),
        },
    ]);
  }

  static List<Child> _children(Map<String, Object?> story) {
    final raw = story['children'];
    if (raw is! List || raw.length > Child.most) {
      throw const FormatException('Save field "children" is invalid.');
    }
    return List.unmodifiable([
      for (final c in raw)
        switch (c) {
          {
            'name': final String name,
            'girl': final bool girl,
            'born': final int born,
            'named': final bool named,
          }
              when Child.cleanName(name) != null =>
            Child(
              name: Child.cleanName(name)!,
              isGirl: girl,
              born: born,
              named: named,
            ),
          _ => throw const FormatException('A child is invalid.'),
        },
    ]);
  }

  static Map<String, int> _boughtAt(Map<String, Object?> story) {
    final raw = story['boughtAt'];
    if (raw is! Map<String, Object?>) {
      throw const FormatException('Save field "boughtAt" is invalid.');
    }
    return Map.unmodifiable({for (final id in raw.keys) id: _int(raw, id)});
  }

  static Map<String, Memory> _memories(Map<String, Object?> story) {
    final raw = story['memories'];
    if (raw is! Map<String, Object?>) {
      throw const FormatException('Save field "memories" is invalid.');
    }
    return Map.unmodifiable({
      for (final MapEntry(:key, :value) in raw.entries)
        key: switch (value) {
          final Map<String, Object?> m => (
            minute: _int(m, 'minute'),
            times: _int(m, 'times'),
          ),
          _ => throw const FormatException('A memory is invalid.'),
        },
    });
  }

  static bool _inRange(int lifePoints, int maxPoints) =>
      lifePoints >= 0 && lifePoints <= maxPoints * lifePoint;

  static LifeState _life(Map<String, Object?> json, int version) {
    final raw = json['life'];
    if (raw is! Map<String, Object?>) {
      throw const FormatException('Save field "life" is missing.');
    }
    final choices = raw['choices'];
    if (choices is! Map<String, Object?> ||
        choices.values.any((v) => v is! String)) {
      throw const FormatException('Save field "choices" is invalid.');
    }
    return LifeState(
      energy: _int(raw, 'energy'),
      happiness: _int(raw, 'happiness'),
      health: _int(raw, 'health'),
      choices: Map.unmodifiable(choices.cast<String, String>()),
      exhaustionsToday: _int(raw, 'exhaustionsToday'),
      dayStartWorthCents: _int(raw, 'dayStartWorthCents'),
      happyDays: _int(raw, 'happyDays'),
      freeDays: _int(raw, 'freeDays'),
      debtFreeDays: _int(raw, 'debtFreeDays'),
      // Format 13 added prison for debt and the happiness trend.
      debtDays: version < 13 ? 0 : _int(raw, 'debtDays'),
      happinessTrend: version < 13 ? 0 : _int(raw, 'happinessTrend'),
      // Format 9 added boosters.
      boosterUses: version < 9 ? const {} : _uses(raw),
      // Not in older saves: prices start climbing from now on.
      boosterBuys: raw.containsKey('boosterBuys')
          ? _minutes(raw, 'boosterBuys')
          : const {},
      effects: version < 9 ? const [] : _effects(raw),
      upgrades: version < 9 ? const {} : _strings(raw, 'upgrades'),
      upgradesOff: version < 9 ? const {} : _strings(raw, 'upgradesOff'),
      napUntilMinute: version < 9 ? 0 : _int(raw, 'napUntil'),
    );
  }

  static Map<String, List<int>> _uses(Map<String, Object?> json) {
    final raw = json['boosterUses'];
    if (raw is! Map<String, Object?>) {
      throw const FormatException('Save field "boosterUses" is missing.');
    }
    return Map.unmodifiable({
      for (final MapEntry(:key, :value) in raw.entries)
        if (value is List && value.every((m) => m is int && m >= 0))
          key: List<int>.unmodifiable(value.cast<int>())
        else
          key: throw FormatException('Uses of "$key" are invalid.'),
    });
  }

  static List<TimedEffect> _effects(Map<String, Object?> json) {
    final raw = json['effects'];
    if (raw is! List) {
      throw const FormatException('Save field "effects" is missing.');
    }
    return List.unmodifiable([
      for (final e in raw)
        if (e is Map<String, Object?>)
          TimedEffect(
            kind: TimedEffectKind.values.firstWhere(
              (k) => k.name == e['kind'],
              orElse: () => throw const FormatException('Unknown effect.'),
            ),
            percent: _int(e, 'percent'),
            untilMinute: _int(e, 'until'),
          )
        else
          throw const FormatException('An effect is invalid.'),
    ]);
  }

  static Set<String> _strings(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is List && value.every((e) => e is String)) {
      return Set.unmodifiable(value.cast<String>());
    }
    throw FormatException('Save field "$key" is not a list of names.');
  }

  static int? _optionalInt(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value == null || value is int) return value as int?;
    throw FormatException('Save field "$key" is not a number.');
  }

  static Map<String, Object?> _encodeEconomy(Economy e) => {
    'historyYear': e.historyYear,
    'runYearsLeft': e.runYearsLeft,
    'priceLevel': e.priceLevel,
    'wageLevel': e.wageLevel,
    'prices': e.marketPrices,
    'market': {
      for (final h in e.marketHistory.entries) h.key: _encodeHistory(h.value),
    },
    'portfolio': {
      for (final h in e.portfolioHistory.entries)
        h.key: _encodeHistory(h.value),
    },
  };

  static Map<String, Object?> _encodeHistory(ValueHistory h) => {
    'start': h.startDay,
    'weekly': h.weekly,
    'daily': h.daily,
  };

  static Economy _economy(Map<String, Object?> json) {
    final raw = json['economy'];
    if (raw is! Map<String, Object?>) {
      throw const FormatException('Save field "economy" is missing.');
    }
    final prices = raw['prices'];
    if (prices is! Map<String, Object?> ||
        prices.values.any((v) => v is! int || v < 1)) {
      throw const FormatException('Save field "prices" is invalid.');
    }
    final economy = Economy(
      historyYear: _int(raw, 'historyYear'),
      runYearsLeft: _int(raw, 'runYearsLeft'),
      priceLevel: _int(raw, 'priceLevel'),
      wageLevel: _int(raw, 'wageLevel'),
      marketPrices: Map.unmodifiable(prices.cast<String, int>()),
      marketHistory: _histories(raw, 'market'),
      portfolioHistory: _histories(raw, 'portfolio'),
    );
    if (economy.historyYear < marketFirstYear ||
        economy.historyYear > marketLastYear ||
        economy.runYearsLeft < 0 ||
        economy.priceLevel < 1 ||
        economy.wageLevel < 1) {
      throw const FormatException('Save economy has impossible values.');
    }
    return economy;
  }

  static Map<String, ValueHistory> _histories(
    Map<String, Object?> json,
    String key,
  ) {
    final raw = json[key];
    if (raw is! Map<String, Object?>) {
      throw FormatException('Save field "$key" is missing.');
    }
    final out = <String, ValueHistory>{};
    for (final MapEntry(key: id, :value) in raw.entries) {
      if (value is! Map<String, Object?>) {
        throw FormatException('History "$id" is invalid.');
      }
      List<int> ints(String k) {
        final list = value[k];
        if (list is List && list.every((e) => e is int)) {
          return List.unmodifiable(list.cast<int>());
        }
        throw FormatException('History "$id" has an invalid "$k".');
      }

      out[id] = ValueHistory(
        startDay: _int(value, 'start'),
        weekly: ints('weekly'),
        daily: ints('daily'),
      );
    }
    return Map.unmodifiable(out);
  }

  /// Game minutes by id; unlike levels, 0 is kept.
  static Map<String, int> _minutes(Map<String, Object?> json, String key) {
    final raw = json[key];
    if (raw is! Map<String, Object?>) {
      throw FormatException('Save field "$key" is missing.');
    }
    return Map.unmodifiable({
      for (final MapEntry(:key, :value) in raw.entries)
        if (value is int && value >= 0)
          key: value
        else
          key: throw FormatException('"$key" has an invalid value.'),
    });
  }

  static Map<String, int> _levels(Map<String, Object?> json, String key) {
    final raw = json[key];
    if (raw is! Map<String, Object?>) {
      throw FormatException('Save field "$key" is missing.');
    }
    final levels = <String, int>{};
    for (final MapEntry(:key, :value) in raw.entries) {
      if (value is! int || value < 0) {
        throw FormatException('Skill "$key" has an invalid level.');
      }
      if (value > 0) levels[key] = value;
    }
    return Map.unmodifiable(levels);
  }

  static Map<String, Holding> _holdings(Map<String, Object?> json) {
    final raw = json['holdings'];
    if (raw is! Map<String, Object?>) {
      throw const FormatException('Save field "holdings" is missing.');
    }
    final holdings = <String, Holding>{};
    for (final MapEntry(:key, :value) in raw.entries) {
      if (value is! Map<String, Object?>) {
        throw FormatException('Holding "$key" is invalid.');
      }
      holdings[key] = Holding(
        value: Money.cents(_int(value, 'valueCents')),
        invested: Money.cents(_int(value, 'investedCents')),
      );
    }
    return Map.unmodifiable(holdings);
  }

  /// Contracts from before format 6 were not linked to the market; they
  /// become bets on the market going up from [marketPrice].
  static List<OptionContract> _options(
    Map<String, Object?> json,
    int version,
    int marketPrice,
  ) {
    final raw = json['options'];
    if (raw is! List) {
      throw const FormatException('Save field "options" is missing.');
    }
    return List.unmodifiable([
      for (final c in raw)
        if (c is Map<String, Object?>)
          version < 6
              ? OptionContract(
                  stake: Money.cents(_int(c, 'stakeCents')),
                  expiresMinute: _int(c, 'expiresMinute'),
                  startPrice: marketPrice,
                )
              : OptionContract(
                  stake: Money.cents(_int(c, 'stakeCents')),
                  expiresMinute: _int(c, 'expiresMinute'),
                  up: c['up'] == true,
                  startPrice: _int(c, 'startPrice'),
                  payoutFactor: _int(c, 'payoutFactor'),
                )
        else
          throw const FormatException('An options contract is invalid.'),
    ]);
  }

  static Map<String, InvestmentReturns> _returns(Map<String, Object?> json) {
    final raw = json['returns'];
    if (raw is! Map<String, Object?>) {
      throw const FormatException('Save field "returns" is missing.');
    }
    final out = <String, InvestmentReturns>{};
    for (final MapEntry(:key, :value) in raw.entries) {
      if (value is! Map<String, Object?>) {
        throw FormatException('Returns of "$key" are invalid.');
      }
      out[key] = InvestmentReturns(
        paidOut: Money.cents(_int(value, 'paidOutCents')),
        realized: Money.cents(_int(value, 'realizedCents')),
      );
    }
    return Map.unmodifiable(out);
  }

  static GameStats _stats(Map<String, Object?> json, int version) {
    final raw = json['stats'];
    if (raw is! Map<String, Object?>) {
      throw const FormatException('Save field "stats" is missing.');
    }
    Money money(String key) => Money.cents(_int(raw, key));
    return GameStats(
      taps: _int(raw, 'taps'),
      workEarned: money('workEarned'),
      gigs: _int(raw, 'gigs'),
      gigEarned: money('gigEarned'),
      interestEarned: money('interestEarned'),
      livingPaid: money('livingPaid'),
      upgradeSpent: money('upgradeSpent'),
      itemSpent: money('itemSpent'),
      storeCash: money('storeCash'),
      peakBalance: money('peakBalance'),
      investmentIncome: version < 4 ? Money.zero : money('investmentIncome'),
      investmentGains: version < 4 ? Money.zero : money('investmentGains'),
      feesPaid: version < 4 ? Money.zero : money('feesPaid'),
      skillSpent: version < 4 ? Money.zero : money('skillSpent'),
      exhaustions: version < 8 ? 0 : _int(raw, 'exhaustions'),
      boostSpent: version < 9 ? Money.zero : money('boostSpent'),
    );
  }

  static int _int(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is int) return value;
    throw FormatException('Save field "$key" is missing or not a number.');
  }
}
