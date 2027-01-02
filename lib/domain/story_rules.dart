import 'dart:math';

import '../l10n/tr.dart';
import 'booster.dart';
import 'child.dart';
import 'game_config.dart';
import 'game_engine.dart';
import 'game_state.dart';
import 'life.dart';
import 'life_event.dart';
import 'money.dart';
import 'random.dart';
import 'scenario_rules.dart';
import 'scenario.dart';
import 'story_state.dart';
import 'venture.dart';
import 'visit.dart';

/// The rules around the job: team, businesses, dreams, projects, deals,
/// life events, family and retirement.
extension StoryRules on GameEngine {
  /// Random numbers for this moment. They come from the game's seed but do
  /// not use it up, so markets move the same with or without them.
  GameRandom _dice(GameState s, int salt) =>
      GameRandom((s.rngSeed ^ (s.elapsedMinutes * 7919)) + salt)..nextDouble();

  Money _taps(GameState s, int taps) => usualRatePerClick(s).times(taps);

  GameState _pay(GameState s, Money amount, StoryState story) {
    final balance = s.balance + amount;
    return s.copyWith(
      balance: balance,
      story: story,
      stats: s.stats.withBalance(balance),
    );
  }

  // Ventures -----------------------------------------------------------------

  VentureSpec ventureById(String id) => config.ventures.firstWhere(
    (v) => v.id == id,
    orElse: () => throw ArgumentError.value(id, 'id', 'unknown venture'),
  );

  Iterable<VentureSpec> ownedVentures(GameState s, VentureGroup group) => config
      .ventures
      .where((v) => v.group == group && s.story.ventures.contains(v.id));

  /// What [id] costs now. The rival who bought it wants much more.
  Money venturePrice(GameState s, String id) {
    final price = _usualPrice(s, id);
    return s.story.soldToRival == id
        ? Money.cents(price.cents * config.buyBackPercent ~/ 100)
        : price;
  }

  Money _usualPrice(GameState s, String id) =>
      inflated(s, ventureById(id).cost);

  /// Notes the role and the net worth once for every age.
  GameState withYearNoted(GameState s) {
    final age = ageYears(s);
    if (age <= (s.story.years.lastOrNull?.age ?? 0)) return s;
    return s.copyWith(
      story: s.story.copyWith(
        years: [
          ...s.story.years,
          (age: age, role: roleIndex(s), worthCents: netWorth(s).cents),
        ],
      ),
    );
  }

  bool isVentureUnlocked(GameState s, VentureSpec v) =>
      roleIndex(s) >= v.unlockRoleIndex &&
      !conditionsOf(s).blockedVentures.contains(v.id) &&
      (v.requires == null || s.story.ventures.contains(v.requires));

  /// Whether hard times keep [v] out of reach: blocked itself, or in need of
  /// a business that is.
  bool isVentureBlocked(GameState s, VentureSpec v) {
    final blocked = conditionsOf(s).blockedVentures;
    if (blocked.contains(v.id)) return true;
    final first = v.requires;
    return first != null &&
        !s.story.ventures.contains(first) &&
        isVentureBlocked(s, ventureById(first));
  }

  bool canBuyVenture(GameState s, String id) =>
      !s.isOver &&
      !s.story.ventures.contains(id) &&
      isVentureUnlocked(s, ventureById(id)) &&
      s.balance >= venturePrice(s, id);

  GameState buyVenture(GameState s, String id) {
    if (!canBuyVenture(s, id)) {
      throw const GameRuleException('This cannot be bought now.');
    }
    final price = venturePrice(s, id);
    return s.copyWith(
      balance: s.balance - price,
      story: s.story.copyWith(
        ventures: {...s.story.ventures, id},
        boughtAt: {id: s.elapsedMinutes, ...s.story.boughtAt},
        soldToRival: s.story.soldToRival == id ? null : s.story.soldToRival,
        ventureSpent: s.story.ventureSpent + price,
      ),
    );
  }

  /// What selling business [id] brings: most of what it costs today.
  Money ventureResale(GameState s, String id) => Money.cents(
    _usualPrice(s, id).cents * config.ventureResalePercent ~/ 100,
  );

  /// The business built on top of [id], which has to be sold first.
  VentureSpec? soldBefore(GameState s, String id) => config.ventures
      .where((v) => v.requires == id && s.story.ventures.contains(v.id))
      .firstOrNull;

  bool canSellVenture(GameState s, String id) =>
      !s.isOver &&
      ventureById(id).group == VentureGroup.business &&
      s.story.ventures.contains(id) &&
      soldBefore(s, id) == null;

  GameState sellVenture(GameState s, String id) {
    if (!canSellVenture(s, id)) {
      throw const GameRuleException('This cannot be sold now.');
    }
    final price = ventureResale(s, id);
    return _pay(
      s,
      price,
      s.story.copyWith(
        ventures: {...s.story.ventures}..remove(id),
        ventureSpent: s.story.ventureSpent - price,
      ),
    );
  }

  /// The business worth most among those that can be sold now.
  VentureSpec? biggestBusiness(GameState s) {
    VentureSpec? best;
    for (final v in ownedVentures(s, VentureGroup.business)) {
      if (!canSellVenture(s, v.id)) continue;
      if (best == null || v.cost > best.cost) best = v;
    }
    return best;
  }

  /// What all businesses would sell for, as part of net worth.
  Money businessValue(GameState s) => ownedVentures(
    s,
    VentureGroup.business,
  ).fold(Money.zero, (sum, v) => sum + ventureResale(s, v.id));

  /// What business [v] earns a day now, after inflation and with the Tax
  /// skill.
  Money businessIncome(GameState s, VentureSpec v) => v.incomePerDay.scaledBy(
    s.economy.priceFactor *
        (1 + s.skillLevel('tax') * config.taxPercentPerLevel / 100) *
        workPercent(s) /
        100,
  );

  Money businessIncomePerDay(GameState s) => ownedVentures(
    s,
    VentureGroup.business,
  ).fold(Money.zero, (sum, v) => sum + businessIncome(s, v));

  /// Whether the team has stopped because the player has not worked lately.
  bool isTeamIdle(GameState s) =>
      s.elapsedMinutes - s.story.lastWorkMinute >
      config.teamAloneDays * GameConfig.minutesPerDay;

  /// The team's work a day, in hundredths of a tap.
  int teamWorkPerDay(GameState s) => isTeamIdle(s)
      ? 0
      : ownedVentures(
              s,
              VentureGroup.team,
            ).fold(0, (sum, v) => sum + v.tapsPer100Days) *
            workPercent(s) ~/
            100;

  Money teamIncome(GameState s, int tapsPer100Days) =>
      Money.cents(usualRatePerClick(s).cents * tapsPer100Days ~/ 100);

  /// What the team earns a day. It depends on the player's own rate, and is
  /// work, not passive income.
  Money teamIncomePerDay(GameState s) => teamIncome(s, teamWorkPerDay(s));

  // Family -------------------------------------------------------------------

  bool hasPartner(GameState s) => s.story.flags.contains(partnerFlag);

  /// The children who still live at home.
  Iterable<Child> kidsAtHome(GameState s) =>
      s.story.children.where((c) => childAge(s, c) < config.moveOutAge);

  /// Happiness from family and dreams a day, in life points.
  int storyHappinessPerDay(GameState s) {
    if (s.story.ventures.isEmpty && s.story.flags.isEmpty) return 0;
    var sum = ownedVentures(
      s,
      VentureGroup.dream,
    ).fold(0, (sum, v) => sum + v.happinessPerDay);
    if (hasPartner(s)) {
      sum +=
          config.partnerHappiness *
          (100 + 10 * s.skillLevel('relationships')) ~/
          100;
    }
    final children = s.story.children.length;
    if (children > 0) {
      // Each further child adds less, so five do not make five times happy.
      final all =
          config.kidsHappiness *
          config.kidsHappinessPercent[children - 1] *
          (100 + 10 * s.skillLevel('parenting'));
      // Every hurt takes some of a child's joy; from 8 on, none is left.
      var joy = 0;
      for (var i = 0; i < children; i++) {
        joy += max(0, 8 - childResentment(s, i));
      }
      sum += all * joy ~/ (80000 * children);
    }
    return sum;
  }

  /// What children at home cost a day, before inflation and lifestyle. Each
  /// further child costs less than the first.
  Money kidsBaseCost(GameState s) {
    final kids = kidsAtHome(s).length;
    if (kids == 0) return Money.zero;
    return config.kidsCostPerDay.scaledBy(
      (1 + 0.7 * (kids - 1)) * (1 - 0.05 * s.skillLevel('parenting')),
    );
  }

  /// A life with a child that is not in the list yet: one that starts with a
  /// baby, or one from before children had names.
  GameState _withChild(GameState s) {
    if (s.story.children.isNotEmpty || !s.story.flags.contains(kidsFlag)) {
      return s;
    }
    final answer = s.story.answers
        .where((a) => a.event == childEventId && a.choice == 0)
        .lastOrNull;
    return _addChild(
      s,
      answer?.minute ??
          // Without answers the birth is not known: most come around 30.
          (s.story.eventLog.contains(childEventId)
              ? min(s.elapsedMinutes, minutesToAge(s, 30))
              : 0),
    );
  }

  /// A son or a daughter, with a name until the player chooses one.
  GameState _addChild(GameState s, int born) {
    final dice = _dice(s, 4);
    final isGirl = dice.chance(0.5);
    final names = Child.suggestions(s.story.children, girl: isGirl);
    return s.copyWith(
      story: s.story.copyWith(
        children: [
          ...s.story.children,
          Child.unnamed(
            name: names[(dice.nextDouble() * names.length).floor()],
            isGirl: isGirl,
            born: born,
          ),
        ],
      ),
    );
  }

  /// The player names child number [index] as [typed].
  GameState nameChild(GameState s, int index, String typed) {
    final child = s.story.children.elementAtOrNull(index);
    final name = Child.cleanName(typed);
    if (child == null || name == null) {
      throw const GameRuleException('There is nobody to name.');
    }
    return s.copyWith(
      story: s.story.copyWith(
        children: [...s.story.children]
          ..[index] = Child(name: name, isGirl: child.isGirl, born: child.born),
      ),
    );
  }

  /// The child the waiting event is about; the oldest if it does not say.
  Child eventChild(GameState s) =>
      s.story.children.elementAtOrNull(s.story.eventChild ?? 0) ??
      s.story.children.firstOrNull ??
      const Child(name: 'Emma', isGirl: true);

  /// The [text] of the waiting event with the child's name, see [Child.tell].
  String tell(GameState s, String text) => eventChild(s).tell(text);

  // Projects -----------------------------------------------------------------

  bool projectsOpen(GameState s) => roleIndex(s) >= projectsRoleIndex;

  /// The bonus a project of [size] would pay if started now.
  Money projectPay(GameState s, ProjectSize size) =>
      Money.cents(_taps(s, size.taps).cents * size.bonusPercent ~/ 100);

  bool canStartProject(GameState s) =>
      projectsOpen(s) && s.story.project == null && !s.isOver;

  /// The project sizes on offer; hard times may take some away.
  List<ProjectSize> projectSizes(GameState s) => [
    for (final size in ProjectSize.values)
      if (!conditionsOf(s).blockedProjects.contains(size)) size,
  ];

  GameState startProject(GameState s, ProjectSize size) {
    if (!canStartProject(s) || !projectSizes(s).contains(size)) {
      throw const GameRuleException('No project can be started now.');
    }
    return s.copyWith(
      story: s.story.copyWith(
        project: Project(
          size: size,
          roleIndex: roleIndex(s),
          workLeft: size.taps * 100,
          pay: projectPay(s, size),
          untilMinute: s.elapsedMinutes + size.days * GameConfig.minutesPerDay,
        ),
      ),
    );
  }

  /// Moves the running project forward by [work] hundredths of a tap, and
  /// pays its bonus when it is done.
  GameState workOnProject(GameState s, int work) {
    final project = s.story.project;
    if (project == null || work <= 0) return s;
    final left = project.workLeft - work;
    if (left > 0) {
      return s.copyWith(
        story: s.story.copyWith(project: project.withWorkLeft(left)),
      );
    }
    return _cheer(
      _pay(
        s,
        project.pay,
        s.story.copyWith(
          project: null,
          projectsDone: s.story.projectsDone + 1,
          projectEarned: s.story.projectEarned + project.pay,
        ),
      ),
      2 * lifePoint,
    );
  }

  GameState _cheer(GameState s, int happiness) => s.copyWith(
    life: s.life.copyWith(
      happiness: (s.life.happiness + happiness).clamp(0, maxHappiness(s)),
    ),
  );

  // Deals --------------------------------------------------------------------

  bool dealsOpen(GameState s) => roleIndex(s) >= dealsRoleIndex;

  /// The stake of a deal made now: some taps of work at today's pay.
  Money dealStake(GameState s) => _taps(s, config.dealTaps);

  bool canMakeDeal(GameState s) =>
      dealsOpen(s) &&
      s.story.deal == null &&
      !s.isOver &&
      s.balance >= dealStake(s);

  GameState makeDeal(GameState s, DealRisk risk) {
    if (!canMakeDeal(s)) {
      throw const GameRuleException('No deal can be made now.');
    }
    final stake = dealStake(s);
    return s.copyWith(
      balance: s.balance - stake,
      story: s.story.copyWith(
        deal: Deal(
          risk: risk,
          stake: stake,
          untilMinute:
              s.elapsedMinutes + config.dealDays * GameConfig.minutesPerDay,
        ),
      ),
    );
  }

  GameState _settleDeal(GameState s) {
    final deal = s.story.deal;
    if (deal == null || s.elapsedMinutes < deal.untilMinute) return s;
    final won = _dice(s, 3).chance(deal.risk.chancePercent / 100);
    final percent = won ? deal.risk.winPercent : deal.risk.losePercent;
    final back = Money.cents(deal.stake.cents * percent ~/ 100);
    return _pay(
      s,
      back,
      s.story.copyWith(
        deal: null,
        dealsWon: s.story.dealsWon + (won ? 1 : 0),
        dealsLost: s.story.dealsLost + (won ? 0 : 1),
        dealProfit: s.story.dealProfit + back - deal.stake,
      ),
    );
  }

  // Life events --------------------------------------------------------------

  LifeEventSpec? pendingEvent(GameState s) =>
      config.events.where((e) => e.id == s.story.pendingEvent).firstOrNull;

  LifeEventSpec? get childEvent =>
      config.events.where((e) => e.id == childEventId).firstOrNull;

  /// Whether the player can bring up having a child, or another one: with a
  /// wife or girlfriend, at the right age, a year after the last one, and
  /// with no other event waiting for an answer.
  bool canAskForChild(GameState s) {
    final child = childEvent;
    if (child == null || s.isOver || s.story.pendingEvent != null) return false;
    final age = ageYears(s);
    final children = s.story.children;
    return age >= child.minAge &&
        age <= child.maxAge &&
        s.story.flags.containsAll(child.needs) &&
        (children.isEmpty
            ? !child.without.any(s.story.flags.contains)
            : children.length < Child.most && childAge(s, children.last) >= 1);
  }

  GameState askForChild(GameState s) {
    if (!canAskForChild(s)) {
      throw const GameRuleException('Not the time for a child.');
    }
    return _withEvent(
      s,
      s.story.children.isEmpty ? childEventId : anotherChildEventId,
    );
  }

  GameState _withEvent(GameState s, String id, {int? child}) => s.copyWith(
    story: s.story.copyWith(pendingEvent: id, eventChild: child),
  );

  /// The player's age at game minute [minute], with its fraction.
  double ageAt(GameState s, int minute) =>
      ageOnDay(s, minute ~/ GameConfig.minutesPerDay);

  /// How old [child] is, with the fraction of the year.
  double childAge(GameState s, Child child) =>
      max(0, ageAt(s, s.elapsedMinutes) - ageAt(s, child.born));

  /// What [answer] did to the child it was about, see
  /// [EventOutcome.childHurt].
  int hurtOf(EventAnswer answer) => _outcomeOf(answer)?.childHurt ?? 0;

  EventOutcome? _outcomeOf(EventAnswer answer) => config.events
      .where((e) => e.id == answer.event)
      .firstOrNull
      ?.choices
      .elementAtOrNull(answer.choice)
      ?.outcomes
      .elementAtOrNull(answer.outcome);

  /// What brothers and sisters feel of a [hurt] to one of them: they talk to
  /// each other. Half of it, and nothing of a small one.
  static int siblingHurt(int hurt) =>
      hurt.abs() < 2 ? 0 : (hurt.abs() + 1) ~/ 2 * hurt.sign;

  /// What child number [index] holds against the player, from 0. Making up
  /// for something takes away from it, but cannot be saved up. From 2 the
  /// child resents the player, from 5 it wants nothing to do with them.
  int childResentment(GameState s, int index) {
    final born = s.story.children.elementAtOrNull(index)?.born ?? 0;
    return s.story.answers.fold(0, (sum, a) {
      if (a.minute < born) return sum;
      final hurt = hurtOf(a);
      // Old answers do not say which child: there was only one.
      if ((a.child ?? 0) == index) return max(0, sum + hurt);
      return _understands(s, born, a.minute)
          ? max(0, sum + siblingHurt(hurt))
          : sum;
    });
  }

  /// Whether a child born at minute [born] is old enough at [minute] to hear
  /// what happened to a brother or sister.
  bool _understands(GameState s, int born, int minute) =>
      ageAt(s, minute) - ageAt(s, born) >= config.siblingsTalkFrom;

  /// The brothers and sisters of child number [index] who are old enough to
  /// hear about it.
  List<Child> siblingsOf(GameState s, int index) => [
    for (final (i, c) in s.story.children.indexed)
      if (i != index && _understands(s, c.born, s.elapsedMinutes)) c,
  ];

  /// The numbers of the children [e] can be about now.
  List<int> _childrenFor(GameState s, LifeEventSpec e) => [
    for (final (i, c) in s.story.children.indexed)
      if (_childFits(s, e, i, c)) i,
  ];

  bool _childFits(GameState s, LifeEventSpec e, int index, Child child) {
    final age = childAge(s, child);
    if (age < e.childFrom! || age >= e.childTo + 1) return false;
    if (e.daughterOnly && !child.isGirl) return false;
    if (e.recalls != null && !_isRecalled(s, e, index)) return false;
    if (e.milestone != null &&
        s.story.answers.any(
          (a) =>
              (a.child ?? 0) == index &&
              config.events.any(
                (other) =>
                    other.milestone == e.milestone && other.id == a.event,
              ),
        )) {
      return false;
    }
    final hurt = childResentment(s, index);
    return hurt >= e.minHurt && hurt <= (e.maxHurt ?? hurt);
  }

  /// The child [e] is about. One that is already hurt gets into trouble with
  /// the player more often.
  int? _pickChild(GameState s, LifeEventSpec e) {
    if (e.childFrom == null) return null;
    final possible = [
      for (final i in _childrenFor(s, e))
        ...List.filled(1 + childResentment(s, i), i),
    ];
    if (possible.isEmpty) return null;
    return possible[(_dice(s, 5).nextDouble() * possible.length).floor()];
  }

  /// Every child has its own memory of a choice.
  static String _memoryKey(String name, int? child) =>
      child == null || child == 0 ? name : '$name@$child';

  /// Whether the choice [e] is about was made, long enough ago.
  bool _isRecalled(GameState s, LifeEventSpec e, [int? child]) {
    final memory = s.story.memories[_memoryKey(e.recalls!, child)];
    return memory != null &&
        memory.times >= e.recallTimes &&
        ageAt(s, s.elapsedMinutes) - ageAt(s, memory.minute) >= e.yearsLater;
  }

  /// Whether [e] can come now, when it was not among the last [gap] events.
  bool _canHappen(GameState s, LifeEventSpec e, [int? gap]) {
    final log = s.story.eventLog;
    final age = ageYears(s);
    // What is urgent may come back soon, but never twice in a row.
    final others = e.repeatGap ?? (e.urgent ? 1 : gap ?? config.eventRepeatGap);
    return !e.onlyCalled &&
        !conditionsOf(s).blockedEvents.contains(e.id) &&
        !scenarioOf(s).skipsEvents.contains(e.id) &&
        roleIndex(s) >= e.minRole &&
        roleIndex(s) <= e.maxRole &&
        age >= e.minAge &&
        age <= e.maxAge &&
        s.story.flags.containsAll(e.needs) &&
        !e.without.any(s.story.flags.contains) &&
        (!e.needsTeam || ownedVentures(s, VentureGroup.team).isNotEmpty) &&
        (!e.needsBusiness || biggestBusiness(s) != null) &&
        (e.childFrom == null
            ? e.recalls == null || _isRecalled(s, e)
            : _childrenFor(s, e).isNotEmpty) &&
        (!e.once || !log.contains(e.id)) &&
        !log.contains(e.notAfter) &&
        !log.skip(max(0, log.length - others)).contains(e.id);
  }

  int _eventPause(GameState s) =>
      config.eventEveryDays[min(
        roleIndex(s),
        config.eventEveryDays.length - 1,
      )] *
      GameConfig.minutesPerDay *
      conditionsOf(s).eventPausePercent ~/
      100;

  GameState _maybeEvent(GameState s) {
    // An event that is no longer in the game does not block the next one.
    if (pendingEvent(s) != null) return s;
    if (s.elapsedMinutes < s.story.nextEventMinute) return s;
    final urgent = config.events
        .where((e) => e.urgent && _canHappen(s, e))
        .firstOrNull;
    if (urgent != null) {
      return _withEvent(s, urgent.id, child: _pickChild(s, urgent));
    }
    final recalled = config.events
        .where((e) => e.recalls != null && _canHappen(s, e))
        .firstOrNull;
    if (recalled != null) {
      return _withEvent(s, recalled.id, child: _pickChild(s, recalled));
    }
    // Hard times open with an event of their own.
    final flag = conditionsOf(s).flag;
    final own = s.story.eventLog.isEmpty && flag.isNotEmpty;
    List<LifeEventSpec> after(int gap) => [
      for (final e in config.events)
        if (_canHappen(s, e, gap) && (!own || e.needs.contains(flag))) ...[
          e,
          if (e.soon) ...List.filled(20, e),
          if (e.often) ...List.filled(config.oftenEventWeight, e),
          // So does what the player has not seen yet.
          if (!s.story.eventLog.contains(e.id)) ...[e, e, e],
          // What happens once, or needs a family, comes up more often.
          if (e.once || e.needs.isNotEmpty || e.without.isNotEmpty) ...[e, e],
        ],
    ];
    var possible = after(config.eventRepeatGap);
    if (possible.isEmpty) possible = after(config.leastEventRepeatGap);
    if (possible.isEmpty) {
      return s.copyWith(
        story: s.story.copyWith(
          nextEventMinute: s.elapsedMinutes + _eventPause(s),
        ),
      );
    }
    final pick = possible[(_dice(s, 1).nextDouble() * possible.length).floor()];
    return _withEvent(s, pick.id, child: _pickChild(s, pick));
  }

  Money eventCost(GameState s, EventChoice choice) => _taps(s, choice.costTaps);

  bool canChoose(GameState s, EventChoice choice) =>
      choice.costTaps == 0 || s.balance >= eventCost(s, choice);

  /// How the answer [choice] to the waiting event turns out right now.
  EventOutcome eventOutcome(GameState s, EventChoice choice) {
    final total = choice.outcomes.fold(0, (sum, o) => sum + o.weight);
    var roll = _dice(s, 2).nextDouble() * total;
    for (final o in choice.outcomes) {
      roll -= o.weight;
      if (roll < 0) return o;
    }
    return choice.outcomes.last;
  }

  /// The money [outcome] brings; a loss is at most the cash left.
  Money outcomeMoney(GameState s, EventOutcome outcome) {
    final business = outcome.sellsBusinessAt == 0 ? null : biggestBusiness(s);
    var money = _taps(s, outcome.taps);
    if (business != null) {
      money += businessOffer(s, business, outcome.sellsBusinessAt);
    }
    if (outcome.cashPercent != 0 && !s.balance.isNegative) {
      money += Money.cents(s.balance.cents * outcome.cashPercent ~/ 100);
    }
    if (!money.isNegative) return money;
    final most = s.balance.isNegative ? Money.zero : s.balance;
    return -money > most ? -most : money;
  }

  /// [percent] of what business [v] usually sells for.
  Money businessOffer(GameState s, VentureSpec v, int percent) =>
      Money.cents(ventureResale(s, v.id).cents * percent ~/ 100);

  /// What the life remembers after [outcome] of [event]. What the clock
  /// chose ([late]) is not held against the player.
  Map<String, Memory> _memoriesAfter(
    GameState s,
    LifeEventSpec event,
    EventOutcome outcome, {
    required bool late,
  }) {
    final child = event.childFrom == null ? null : s.story.eventChild;
    final memories = {...s.story.memories};
    for (final name in [?event.recalls, ...outcome.forget]) {
      memories.remove(_memoryKey(name, child));
    }
    if (outcome.remember case final name? when !late) {
      final key = _memoryKey(name, child);
      memories[key] = (
        minute: s.elapsedMinutes,
        times: (memories[key]?.times ?? 0) + 1,
      );
    }
    return memories;
  }

  /// Answers the waiting event with choice number [index]; [late] when the
  /// clock did it for the player.
  GameState answerEvent(GameState s, int index, {bool late = false}) {
    final event = pendingEvent(s);
    if (event == null || s.isOver) {
      throw const GameRuleException('Nothing is waiting for an answer.');
    }
    final choice = event.choices[index];
    if (!canChoose(s, choice)) {
      throw const GameRuleException('Not enough cash.');
    }
    final outcome = eventOutcome(s, choice);
    final money = outcomeMoney(s, outcome) - eventCost(s, choice);
    final sold = outcome.sellsBusinessAt == 0 ? null : biggestBusiness(s);
    final usual = sold == null ? Money.zero : ventureResale(s, sold.id);
    final flags = {...s.story.flags, ?outcome.addFlag}
      ..remove(outcome.removeFlag);
    // The player brought up having a child and then let it be: nothing
    // happened, and the next event comes when it would have.
    final onlyTalk =
        const {childEventId, anotherChildEventId}.contains(event.id) &&
        !outcome.newChild &&
        s.elapsedMinutes < s.story.nextEventMinute;
    final effect = outcome.effect;
    final life = s.life;
    final paid = _pay(
      s,
      money,
      s.story.copyWith(
        pendingEvent: null,
        eventChild: null,
        nextEventMinute: onlyTalk
            ? s.story.nextEventMinute
            : s.elapsedMinutes + _eventPause(s),
        eventLog: onlyTalk ? s.story.eventLog : [...s.story.eventLog, event.id],
        answers: onlyTalk
            ? null
            : [
                ...s.story.answers,
                (
                  event: event.id,
                  choice: index,
                  outcome: choice.outcomes.indexOf(outcome),
                  minute: s.elapsedMinutes,
                  child: event.childFrom == null ? null : s.story.eventChild,
                ),
              ],
        flags: flags,
        eventMoney: s.story.eventMoney + money - usual,
        memories: _memoriesAfter(s, event, outcome, late: late),
        ventures: sold == null
            ? null
            : ({...s.story.ventures}..remove(sold.id)),
        ventureSpent: s.story.ventureSpent - usual,
        soldToRival: sold?.id ?? s.story.soldToRival,
      ),
    );
    return (outcome.newChild ? _addChild(paid, s.elapsedMinutes) : paid)
        .copyWith(
          life: life.copyWith(
            happiness: (life.happiness + outcome.happiness * lifePoint).clamp(
              0,
              maxHappiness(s),
            ),
            // An answer never ends a life by itself.
            health: (life.health + outcome.health * lifePoint).clamp(
              min(life.health, lifePoint),
              100 * lifePoint,
            ),
            energy: (life.energy + outcome.energy * lifePoint).clamp(
              0,
              max(life.energy, maxEnergy(s)),
            ),
            effects: [
              ...life.effects,
              if (effect != null)
                TimedEffect(
                  kind: effect,
                  percent: outcome.effectPercent,
                  untilMinute:
                      s.elapsedMinutes +
                      outcome.effectDays * GameConfig.minutesPerDay,
                ),
            ],
          ),
        );
  }

  // The end of a day ---------------------------------------------------------

  /// Pays the team and the businesses, closes a late project, settles the
  /// deal, and may bring a life event. Only taps move a project forward.
  GameState storyDay(GameState day) {
    final s = _withChild(day);
    var next = s;
    final team = teamIncomePerDay(s);
    final business = businessIncomePerDay(s);
    if (team > Money.zero || business > Money.zero) {
      next = _pay(
        s,
        team + business,
        s.story.copyWith(
          teamEarned: s.story.teamEarned + team,
          businessEarned: s.story.businessEarned + business,
        ),
      );
    }
    final project = next.story.project;
    if (project != null && next.elapsedMinutes >= project.untilMinute) {
      next = _cheer(
        next.copyWith(story: next.story.copyWith(project: null)),
        -3 * lifePoint,
      );
    }
    return _maybeEvent(_settleDeal(next));
  }

  // Retirement and legacy ----------------------------------------------------

  /// Whether money comes in without work faster than it goes out.
  bool isFree(GameState s) =>
      halfPaidDaysLeft(s) == 0 && passiveIncomePerDay(s) >= spendingPerDay(s);

  /// Retiring is open from [GameConfig.retireAge] to the financially free,
  /// and from [GameConfig.retireAnywayAge] to everyone.
  bool canRetire(GameState s) =>
      !s.isOver &&
      (ageYears(s) >= config.retireAnywayAge ||
          ageYears(s) >= config.retireAge && isFree(s));

  GameState retire(GameState s) {
    if (!canRetire(s)) {
      throw const GameRuleException('Too early to retire.');
    }
    return s.copyWith(story: s.story.copyWith(retired: true));
  }

  /// The stars this life earns, with the reason for each.
  List<(String, int)> lifeStars(GameState s) {
    final worth = netWorth(s) ~/ s.economy.priceFactor;
    final role = roleIndex(s);
    final dreams = ownedVentures(s, VentureGroup.dream).length;
    int step(int value, List<int> steps) =>
        steps.where((goal) => value >= goal).length;
    return [
      (tr('Wealth'), step(worth, const [100000, 1000000, 10000000, 100000000])),
      (tr('Career'), step(role, const [2, 4, 6])),
      (tr('Dreams come true'), step(dreams, const [2, 5, 9])),
      (
        tr('Family'),
        (hasPartner(s) ? 1 : 0) + (s.story.flags.contains(kidsFlag) ? 1 : 0),
      ),
      (tr('A happy life'), s.life.happiness >= 60 * lifePoint ? 1 : 0),
      (tr('Retired'), s.story.retired ? 2 : 0),
      if (scenarioOf(s).hasGoal) (tr('Goal reached'), goalStars(s)),
    ];
  }

  int starsEarned(GameState s) =>
      lifeStars(s).fold(0, (sum, star) => sum + star.$2);

  /// The stars the life after [s] has: those of the lives before, and those
  /// of this one, if it was lived to its end.
  int starsForNextLife(GameState s) => min(
    config.maxLegacyStars,
    s.story.legacyStars + (s.isOver ? starsEarned(s) : 0),
  );

  /// The life after [ended]: a fresh start in [scenario] (null: not chosen
  /// yet) with what was bought in the store and, if the life was lived to
  /// its end, its stars.
  GameState nextLife(
    GameState ended, {
    required int seed,
    String? scenario = classicScenarioId,
  }) {
    final fresh = newGame(seed: seed, scenario: scenario);
    final stars = starsForNextLife(ended);
    return fresh.copyWith(
      balance: fresh.balance + config.cashPerStar.times(stars),
      perks: ended.perks,
      grantedPurchases: ended.grantedPurchases,
      visit: Visit(number: ended.visit.number, earnedBefore: Money.zero),
      story: fresh.story.copyWith(
        legacyStars: stars,
        goalsReached: ended.story.goalsReached,
      ),
      life: fresh.life.copyWith(
        dayStartWorthCents:
            fresh.life.dayStartWorthCents +
            config.cashPerStar.times(stars).cents,
      ),
    );
  }
}

extension on Money {
  /// Whole dollars after taking out inflation.
  int operator ~/(double factor) =>
      cents ~/ (factor * Money.centsPerDollar).round();
}
