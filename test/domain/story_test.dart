import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/data/save_codec.dart';
import 'package:tap_to_freedom/domain/booster.dart';
import 'package:tap_to_freedom/domain/game_config.dart';
import 'package:tap_to_freedom/domain/game_engine.dart';
import 'package:tap_to_freedom/domain/game_state.dart';
import 'package:tap_to_freedom/domain/life.dart';
import 'package:tap_to_freedom/domain/child.dart';
import 'package:tap_to_freedom/domain/life_event.dart';
import 'package:tap_to_freedom/domain/money.dart';
import 'package:tap_to_freedom/domain/scenario.dart';
import 'package:tap_to_freedom/domain/story_rules.dart';
import 'package:tap_to_freedom/domain/story_state.dart';
import 'package:tap_to_freedom/domain/venture.dart';

/// The real game's rules around the job.
void main() {
  const engine = GameEngine();
  const day = GameConfig.minutesPerDay;

  /// Someone at [role] with cash, at [age].
  GameState at(int role, {int dollars = 1000000, int age = 18}) {
    final levels = {
      for (final u in engine.config.upgrades)
        if (u.unlockRoleIndex < role) u.id: u.maxLevel!,
    };
    final fresh = engine.newGame();
    final s = fresh.copyWith(
      balance: Money.dollars(dollars),
      upgradeLevels: levels,
      elapsedMinutes: engine.minutesToAge(fresh, age),
    );
    expect(engine.roleIndex(s), role);
    return s;
  }

  test('the catalogue is consistent', () {
    final ids = {for (final v in engine.config.ventures) v.id};
    expect(ids, hasLength(engine.config.ventures.length));
    for (final v in engine.config.ventures) {
      expect(v.requires == null || ids.contains(v.requires), isTrue);
    }
    final events = {for (final e in engine.config.events) e.id};
    expect(events, hasLength(engine.config.events.length));
    for (final e in engine.config.events) {
      expect(
        e.choices.any((c) => c.costTaps == 0),
        isTrue,
        reason: '${e.id} needs a free answer',
      );
    }
  });

  test('project and gig names come round only after all were offered', () {
    for (var role = projectsRoleIndex; role < 7; role++) {
      for (final size in ProjectSize.values) {
        final names = {
          for (var done = 0; done < 15; done++) projectName(role, size, done),
        };
        expect(names, hasLength(15), reason: '$role ${size.name}');
      }
    }
    expect(gigNames.toSet(), hasLength(30));
  });

  group('ventures', () {
    test('open with the role and with what comes before', () {
      expect(engine.canBuyVenture(at(3), 'company'), isFalse);
      final s = at(4);
      expect(engine.canBuyVenture(s, 'product'), isFalse);
      expect(
        engine.canBuyVenture(engine.buyVenture(s, 'company'), 'product'),
        isTrue,
      );
    });

    test('a business pays every day and is passive income', () {
      final before = at(3);
      final s = engine.buyVenture(before, 'rental');
      final income = engine.businessIncomePerDay(s);
      expect(income, engine.ventureById('rental').incomePerDay);
      expect(engine.passiveIncomePerDay(s), income);
      final next = engine.storyDay(s);
      expect(next.balance, s.balance + income);
      expect(next.story.businessEarned, income);
    });

    test('a business sells for most of its price, top one first', () {
      var s = engine.buyVenture(at(4), 'company');
      s = engine.buyVenture(s, 'product');
      expect(engine.canSellVenture(s, 'company'), isFalse);
      final cash = s.balance;
      final worth = engine.netWorth(s);
      s = engine.sellVenture(s, 'product');
      expect(s.balance, cash + engine.ventureResale(s, 'product'));
      expect(engine.netWorth(s), worth);
      expect(engine.canSellVenture(s, 'company'), isTrue);
    });

    test('the team works by itself, but is not passive income', () {
      final s = engine.buyVenture(at(2), 'assistant');
      expect(engine.passiveIncomePerDay(s), Money.zero);
      expect(
        engine.teamIncomePerDay(s).cents,
        engine.usualRatePerClick(s).cents * 40 ~/ 100,
      );
      expect(
        engine.storyDay(s).balance - s.balance,
        engine.teamIncomePerDay(s),
      );
    });

    test('the team stops when the player does, and taps bring it back', () {
      final s = engine.buyVenture(at(2), 'assistant');
      final late = s.copyWith(
        elapsedMinutes:
            s.story.lastWorkMinute + (engine.config.teamAloneDays + 1) * day,
      );
      expect(engine.teamIncomePerDay(late), Money.zero);
      expect(
        engine.teamIncomePerDay(engine.click(late)),
        greaterThan(Money.zero),
      );
    });

    test('living without working takes passive income, not a team', () {
      final s = engine.buyVenture(at(2), 'assistant');
      expect(
        engine.resultPerDay(s),
        engine.passiveIncomePerDay(s) - engine.spendingPerDay(s),
      );
    });

    test('dreams and family make life happier', () {
      final s = at(1);
      final happier = engine.buyVenture(s, 'bike');
      expect(
        engine.choicesHappinessPerDay(happier),
        greaterThan(engine.choicesHappinessPerDay(s)),
      );
      final family = s.copyWith(
        story: s.story.copyWith(
          flags: {partnerFlag, kidsFlag},
          children: [const Child(name: 'Leo', isGirl: false)],
        ),
      );
      expect(engine.storyHappinessPerDay(family), greaterThan(0));
      expect(
        engine.regularSpendingPerDay(family),
        greaterThan(engine.regularSpendingPerDay(s)),
      );
    });
  });

  group('projects', () {
    test('taps finish a project, which pays its bonus', () {
      var s = engine.startProject(at(1), ProjectSize.small);
      final pay = s.story.project!.pay;
      final rate = engine.ratePerClick(s);
      final cash = s.balance;
      for (var i = 0; i < 60; i++) {
        s = engine.click(s);
      }
      expect(s.story.project, isNull);
      expect(s.story.projectsDone, 1);
      expect(s.balance, cash + rate.times(60) + pay);
    });

    test('nobody works on a project while the player does nothing', () {
      var s = engine.buyVenture(at(2), 'assistant');
      s = engine.startProject(s, ProjectSize.medium);
      final work = s.story.project!.workLeft;
      s = engine.advance(s, 20 * day);
      expect(s.story.project!.workLeft, work);
    });

    test('a late project pays nothing', () {
      var s = engine.startProject(at(1), ProjectSize.small);
      s = engine.advance(s, (ProjectSize.small.days + 1) * day);
      expect(s.story.project, isNull);
      expect(s.story.projectsDone, 0);
      expect(s.story.projectEarned, Money.zero);
    });

    test('are closed to a Trainee', () {
      expect(engine.canStartProject(engine.newGame()), isFalse);
    });
  });

  test('a deal takes the stake, then pays by its result', () {
    var s = engine.makeDeal(at(5), DealRisk.bold);
    final stake = s.story.deal!.stake;
    expect(s.balance, const Money.dollars(1000000) - stake);
    expect(engine.canMakeDeal(s), isFalse);
    s = engine.advance(s, (engine.config.dealDays + 1) * day);
    expect(s.story.deal, isNull);
    expect(s.story.dealsWon + s.story.dealsLost, 1);
    expect(
      s.story.dealProfit,
      s.story.dealsWon == 1
          ? Money.cents(stake.cents * 320 ~/ 100)
          : Money.zero - stake,
    );
  });

  group('life events', () {
    GameState withEvent(GameState s, String id) =>
        s.copyWith(story: s.story.copyWith(pendingEvent: id));

    test('the first comes after a while and waits for an answer', () {
      var s = engine.newGame();
      s = engine.advance(s, (engine.config.firstEventDay - 1) * day);
      expect(s.story.pendingEvent, isNull);
      s = engine.advance(s, 2 * day);
      final event = s.story.pendingEvent;
      expect(event, isNotNull);
      s = engine.advance(s, 30 * day);
      expect(s.story.pendingEvent, event);
      final free = engine
          .pendingEvent(s)!
          .choices
          .indexWhere((c) => c.costTaps == 0);
      s = engine.answerEvent(s, free);
      expect(s.story.pendingEvent, isNull);
      expect(s.story.eventLog, [event]);
      expect(s.story.nextEventMinute, greaterThan(s.elapsedMinutes));
    });

    test('every answer of every event works, and never ends a life', () {
      // Only the front can end one; see scenario_test.dart.
      for (final e in engine.config.events.where((e) => !e.onlyCalled)) {
        for (var i = 0; i < e.choices.length; i++) {
          var s = withEvent(at(6, age: 60), e.id);
          s = s.copyWith(life: s.life.copyWith(health: lifePoint));
          final next = engine.answerEvent(s, i);
          expect(next.isOver, isFalse, reason: e.id);
          expect(next.balance.isNegative, isFalse, reason: e.id);
        }
      }
    });

    test('a couple can ask for a child from 24 to 35', () {
      GameState couple(int age) {
        final s = at(3, age: age);
        return s.copyWith(story: s.story.copyWith(flags: {partnerFlag}));
      }

      expect(engine.canAskForChild(at(3, age: 28)), isFalse);
      expect(engine.canAskForChild(couple(23)), isFalse);
      expect(engine.canAskForChild(couple(24)), isTrue);
      expect(engine.canAskForChild(couple(35)), isTrue);
      expect(engine.canAskForChild(couple(36)), isFalse);
      expect(engine.canAskForChild(withEvent(couple(28), 'wallet')), isFalse);
      final parent = engine.answerEvent(engine.askForChild(couple(28)), 0);
      expect(parent.story.flags, contains(kidsFlag));
      expect(engine.canAskForChild(parent), isFalse);
    });

    test('only talking about a child changes nothing', () {
      var s = at(3, age: 28);
      s = s.copyWith(
        story: s.story.copyWith(
          flags: {partnerFlag},
          nextEventMinute: s.elapsedMinutes + 5000,
        ),
      );
      final after = engine.answerEvent(engine.askForChild(s), 1);
      expect(after.story.pendingEvent, isNull);
      expect(after.story.nextEventMinute, s.story.nextEventMinute);
      expect(after.story.eventLog, s.story.eventLog);
    });

    test('school comes only while the child is 6 to 12', () {
      Set<String?> soon(int childAge, {bool scenarioBaby = false}) {
        final start = at(3);
        final s = scenarioBaby
            ? at(3, age: 18 + childAge)
            : at(3, age: 28 + childAge);
        final parent = s.copyWith(
          story: s.story.copyWith(
            flags: {partnerFlag, kidsFlag},
            eventLog: scenarioBaby ? [] : [childEventId],
            answers: scenarioBaby
                ? []
                : [
                    (
                      event: childEventId,
                      choice: 0,
                      outcome: 0,
                      minute: engine.minutesToAge(start, 28),
                      child: null,
                    ),
                  ],
            nextEventMinute: 0,
          ),
        );
        return {
          for (var seed = 0; seed < 100; seed++)
            engine.storyDay(parent.copyWith(rngSeed: seed)).story.pendingEvent,
        };
      }

      const school = {'school', 'school_play'};
      for (final baby in [false, true]) {
        for (final (age, comes) in [(3, false), (8, true), (14, false)]) {
          expect(
            soon(age, scenarioBaby: baby).intersection(school),
            comes ? school : isEmpty,
            reason: 'child of $age',
          );
        }
      }
    });

    test('a child moves out at about 20, whatever the age of the father', () {
      Set<String?> comes(int born, int childAge) {
        final start = at(3);
        final s = at(3, age: born + childAge);
        final parent = s.copyWith(
          story: s.story.copyWith(
            flags: {partnerFlag, kidsFlag},
            answers: [
              (
                event: childEventId,
                choice: 0,
                outcome: 0,
                minute: engine.minutesToAge(start, born),
                child: null,
              ),
            ],
            nextEventMinute: 0,
          ),
        );
        return {
          for (var seed = 0; seed < 200; seed++)
            engine.storyDay(parent.copyWith(rngSeed: seed)).story.pendingEvent,
        };
      }

      for (final born in [24, 35]) {
        expect(comes(born, 18), isNot(contains('kids_leave')));
        expect(comes(born, 21), {'kids_leave'});
      }
    });

    test('every answer is kept with its choice, outcome and time', () {
      final s = withEvent(at(5, age: 40), 'school_play');
      expect(engine.answerEvent(s, 1).story.answers, [
        (
          event: 'school_play',
          choice: 1,
          outcome: 0,
          minute: s.elapsedMinutes,
          child: null,
        ),
      ]);
    });

    GameState remembers(
      GameState s,
      String key, {
      required int since,
      int times = 1,
      Set<String> flags = const {},
    }) => s.copyWith(
      story: s.story.copyWith(
        flags: flags,
        nextEventMinute: 0,
        memories: {key: (minute: engine.minutesToAge(s, since), times: times)},
      ),
    );
    String? comes(GameState s) => engine.storyDay(s).story.pendingEvent;

    test('every choice the life remembers comes back in an event', () {
      final recalled = {for (final e in engine.config.events) ?e.recalls};
      final remembered = {
        for (final e in engine.config.events)
          for (final c in e.choices)
            for (final o in c.outcomes) ?o.remember,
      };
      expect(recalled, remembered);
    });

    test('a loan comes back ten years later, once', () {
      var s = engine.answerEvent(withEvent(at(5, age: 30), 'friend_loan'), 0);
      expect(s.story.memories.keys, [loanMemory]);
      expect(
        comes(remembers(at(5, age: 39), loanMemory, since: 30)),
        isNot('food_truck'),
      );
      s = remembers(at(5, age: 41), loanMemory, since: 30);
      expect(comes(s), 'food_truck');
      final after = engine.answerEvent(engine.storyDay(s), 0);
      expect(after.story.memories, isEmpty);
    });

    test('a hard choice is explained from both sides, others not at all', () {
      var explained = 0;
      var all = 0;
      for (final e in engine.config.events) {
        for (final o in e.choices.expand((c) => c.outcomes)) {
          expect(o.right == null, o.wrong == null, reason: o.text);
          all++;
          if (o.right != null) explained++;
        }
      }
      expect(explained, greaterThan(10));
      expect(explained, lessThan(all ~/ 4));
    });

    test('a newborn is a son or a daughter and waits for a name', () {
      final girls = <bool>{};
      for (var seed = 0; seed < 20; seed++) {
        var s = withEvent(at(3, age: 28), childEventId);
        s = engine.answerEvent(s.copyWith(rngSeed: seed), 0);
        final child = s.story.children.single;
        girls.add(child.isGirl);
        expect(child.named, isFalse);
        expect(child.born, s.elapsedMinutes);
        s = engine.nameChild(s, 0, '  Ann   Mary ');
        expect(s.story.children, [
          Child(name: 'Ann Mary', isGirl: child.isGirl, born: child.born),
        ]);
        // It stays the same child from then on.
        expect(engine.storyDay(s).story.children, s.story.children);
      }
      expect(girls, hasLength(2));
      // A life that starts with a child gets one on the first day.
      final father = engine.newGame(scenario: 'young_father');
      expect(engine.storyDay(father).story.children, hasLength(1));
      expect(engine.storyDay(engine.newGame()).story.children, isEmpty);
    });

    test('up to five children, a year apart, each with a name', () {
      var s = at(3, age: 24);
      s = s.copyWith(story: s.story.copyWith(flags: {partnerFlag}));
      for (var i = 0; i < Child.most; i++) {
        expect(engine.canAskForChild(s), isTrue, reason: 'child $i');
        s = engine.answerEvent(engine.askForChild(s), 0);
        expect(s.story.children, hasLength(i + 1));
        expect(engine.canAskForChild(s), isFalse);
        s = s.copyWith(
          elapsedMinutes: s.elapsedMinutes + 2 * GameConfig.minutesPerYear,
        );
        s = s.copyWith(elapsedMinutes: engine.minutesToAge(s, 26 + 2 * i));
      }
      expect(engine.ageYears(s), lessThan(36));
      expect(engine.canAskForChild(s), isFalse);
      expect({for (final c in s.story.children) c.name}, hasLength(5));
      expect(
        [for (final c in s.story.children) engine.childAge(s, c).round()],
        [10, 8, 6, 4, 2],
      );
      expect(engine.kidsAtHome(s), hasLength(5));
    });

    group('with two children', () {
      GameState family({
        required int first,
        required int second,
        List<EventAnswer> answers = const [],
        Map<String, Memory> memories = const {},
      }) {
        final s = at(6, age: 58);
        int ago(int years) => engine.minutesToAge(s, 58 - years);
        return s.copyWith(
          story: s.story.copyWith(
            flags: {partnerFlag, kidsFlag},
            children: [
              Child(name: 'Mia', isGirl: true, born: ago(first)),
              Child(name: 'Leo', isGirl: false, born: ago(second)),
            ],
            answers: answers,
            memories: memories,
            nextEventMinute: 0,
          ),
        );
      }

      EventAnswer did(GameState s, String event, int choice, int child) => (
        event: event,
        choice: choice,
        outcome: 0,
        minute: s.elapsedMinutes,
        child: child,
      );

      test('what hurts one hurts the other by about half', () {
        var s = family(first: 15, second: 12);
        final happy = engine.storyHappinessPerDay(s);
        s = s.copyWith(
          story: s.story.copyWith(
            answers: [
              did(s, 'hospital_call', 0, 0),
              did(s, 'move_away', 0, 0),
              did(s, 'school_play', 0, 0),
            ],
          ),
        );
        expect(engine.childResentment(s, 0), 6);
        // Half of the big ones; a missed play is between the two of you.
        expect(engine.childResentment(s, 1), 3);
        expect(engine.storyHappinessPerDay(s), lessThan(happy));
      });

      test('nobody holds what came before their birth against you', () {
        var s = family(first: 15, second: 12);
        s = s.copyWith(
          story: s.story.copyWith(
            answers: [
              (
                event: 'dog_bite',
                choice: 0,
                outcome: 0,
                minute: s.story.children.last.born - 1,
                child: 0,
              ),
            ],
          ),
        );
        expect(engine.childResentment(s, 0), 2);
        expect(engine.childResentment(s, 1), 0);
      });

      test('a baby does not feel what happens to the others', () {
        for (final (age, hurt) in [(1, 0), (3, 0), (5, 2)]) {
          final s = family(first: 15, second: age);
          final after = s.copyWith(
            story: s.story.copyWith(answers: [did(s, 'hospital_call', 0, 0)]),
          );
          expect(engine.childResentment(after, 0), 3);
          expect(engine.childResentment(after, 1), hurt, reason: 'age $age');
          expect(engine.siblingsOf(s, 0), hasLength(hurt == 0 ? 0 : 1));
        }
      });

      test('each moves out at about 20, and only once', () {
        var s = engine.storyDay(family(first: 21, second: 18));
        expect(s.story.pendingEvent, 'kids_leave');
        expect(engine.eventChild(s).name, 'Mia');
        expect(engine.kidsAtHome(s).single.name, 'Leo');
        s = engine.answerEvent(s, 1);
        expect(s.story.answers.last.child, 0);
        s = s.copyWith(story: s.story.copyWith(nextEventMinute: 0));
        expect(engine.storyDay(s).story.pendingEvent, isNot('kids_leave'));
      });

      test('nobody marries twice or has the same baby twice', () {
        final s = family(first: 30, second: 12);
        Set<String?> after(String event) {
          // Cold or warm, the other version must not follow.
          final grown = s.copyWith(
            story: s.story.copyWith(
              answers: [did(s, 'kids_leave', 1, 0), did(s, event, 0, 0)],
              eventLog: ['kids_leave', event],
            ),
          );
          final cold = grown.copyWith(
            story: grown.story.copyWith(
              answers: [
                ...grown.story.answers,
                did(s, 'hospital_call', 0, 0),
                did(s, 'move_away', 0, 0),
              ],
            ),
          );
          return {
            for (final life in [grown, cold])
              for (var seed = 0; seed < 200; seed++)
                engine
                    .storyDay(life.copyWith(rngSeed: seed))
                    .story
                    .pendingEvent,
          };
        }

        for (final event in ['wedding_toast', 'not_invited']) {
          final next = after(event);
          expect(next, isNot(contains('wedding_toast')), reason: event);
          expect(next, isNot(contains('not_invited')), reason: event);
          expect(next, contains('grandchild'), reason: event);
          expect(next, contains('grandchild_unseen'), reason: event);
        }
        for (final event in ['grandchild', 'grandchild_unseen']) {
          final next = after(event);
          expect(next, isNot(contains('grandchild')), reason: event);
          expect(next, isNot(contains('grandchild_unseen')), reason: event);
        }
      });

      test('every child remembers its own school play', () {
        var s = family(first: 11, second: 9);
        GameState play(GameState s, int child, int choice) =>
            engine.answerEvent(
              s.copyWith(
                story: s.story.copyWith(
                  pendingEvent: 'school_play',
                  eventChild: child,
                ),
              ),
              choice,
            );
        s = play(play(s, 1, 0), 0, 1);
        expect(s.story.memories, hasLength(2));
        final later = family(
          first: 27,
          second: 25,
          memories: s.story.memories.map(
            (key, m) => MapEntry(key, (minute: 0, times: m.times)),
          ),
          // Both have moved out.
          answers: [did(s, 'kids_leave', 1, 0), did(s, 'kids_leave', 1, 1)],
        );
        final sunday = engine.storyDay(later);
        expect(sunday.story.pendingEvent, 'quiet_sunday');
        expect(engine.eventChild(sunday).name, 'Leo');
      });
    });

    test('names are cut to size, and never empty', () {
      expect(Child.cleanName(' \n{} '), isNull);
      expect(Child.cleanName('{Name}'), 'Name');
      expect(Child.cleanName('A' * 40), 'A' * Child.maxNameLength);
    });

    test('every text names the child and fits a son and a daughter', () {
      const son = Child(name: 'Leo', isGirl: false);
      const daughter = Child(name: 'Mia', isGirl: true);
      expect(son.tell('{Name}: {He} and {his} dog'), 'Leo: He and his dog');
      expect(daughter.tell('{Name}: {he} and {him}'), 'Mia: she and her');
      for (final e in engine.config.events) {
        for (final text in [
          e.title,
          e.text,
          for (final c in e.choices) ...[
            c.label,
            for (final o in c.outcomes) ...[o.text, ?o.right, ?o.wrong],
          ],
        ]) {
          for (final child in [son, daughter]) {
            expect(child.tell(text), isNot(matches(r'[{}]')), reason: e.id);
          }
        }
      }
    });

    test('the wrong man only comes for a daughter', () {
      Set<String?> comes({required bool isGirl}) {
        final s = at(4, age: 20 + 18);
        final parent = s.copyWith(
          story: s.story.copyWith(
            flags: {partnerFlag, kidsFlag},
            children: [
              Child(
                name: 'Kim',
                isGirl: isGirl,
                born: engine.minutesToAge(s, 19),
              ),
            ],
            nextEventMinute: 0,
          ),
        );
        return {
          for (var seed = 0; seed < 300; seed++)
            engine.storyDay(parent.copyWith(rngSeed: seed)).story.pendingEvent,
        };
      }

      expect(comes(isGirl: true), contains('wrong_love'));
      expect(comes(isGirl: false), isNot(contains('wrong_love')));
    });

    Set<String?> seen(GameState s) => {
      for (var seed = 0; seed < 400; seed++)
        engine
            .storyDay(
              s.copyWith(
                rngSeed: seed,
                story: s.story.copyWith(nextEventMinute: 0),
              ),
            )
            .story
            .pendingEvent,
    };

    test('nobody asks a partner in the firm to stay late', () {
      const ids = {'overtime', 'headhunter'};
      expect(seen(at(2, age: 30)).intersection(ids), ids);
      expect(seen(at(3, age: 30)).intersection(ids), ids);
      for (final role in [4, 5, 6]) {
        expect(seen(at(role, age: 50)).intersection(ids), isEmpty);
      }
    });

    test('whoever starts out married does not marry again', () {
      GameState married(String scenario) {
        final s = engine.newGame(scenario: scenario);
        return s.copyWith(
          elapsedMinutes: engine.minutesToAge(s, 26),
          story: s.story.copyWith(flags: {partnerFlag, kidsFlag}),
        );
      }

      expect(seen(married(classicScenarioId)), contains('wedding'));
      expect(seen(married('young_father')), isNot(contains('wedding')));
    });

    test('no dinner for your parents once your mother needs care', () {
      final s = at(5, age: 50);
      expect(seen(s), contains('parents_anniversary'));
      final after = s.copyWith(
        story: s.story.copyWith(eventLog: ['mother', 'audit']),
      );
      expect(seen(after), isNot(contains('parents_anniversary')));
    });

    test('a life with few events repeats them sooner, never at once', () {
      // Under attack there is not much that can happen.
      var s = engine.newGame(scenario: 'invaded');
      s = s.copyWith(
        elapsedMinutes: 300 * GameConfig.minutesPerDay,
        story: s.story.copyWith(
          flags: {...s.story.flags, generatorFlag, partnerFlag},
        ),
      );
      for (var i = 0; i < 40; i++) {
        s = engine.storyDay(
          s.copyWith(
            rngSeed: i + 1,
            story: s.story.copyWith(nextEventMinute: 0),
          ),
        );
        final id = s.story.pendingEvent;
        expect(id, isNotNull, reason: '$i: ${s.story.eventLog}');
        final log = s.story.eventLog;
        expect(log.skip(max(0, log.length - 5)), isNot(contains(id)));
        s = engine.answerEvent(s, engine.pendingEvent(s)!.lateChoice);
      }
    });

    test('a waiting event that was removed from the game blocks nothing', () {
      final s = withEvent(at(5, age: 40), 'removed_event');
      final next = engine.storyDay(
        s.copyWith(story: s.story.copyWith(nextEventMinute: 0)),
      );
      expect(engine.pendingEvent(next), isNotNull);
    });

    test('what the clock answers is not remembered', () {
      final s = withEvent(at(5, age: 40), 'school_play');
      expect(engine.answerEvent(s, 0).story.memories.keys, [missedPlayMemory]);
      expect(engine.answerEvent(s, 0, late: true).story.memories, isEmpty);
    });

    test('going to a later school play makes up for a missed one', () {
      final missed = engine.answerEvent(
        withEvent(at(5, age: 40), 'school_play'),
        0,
      );
      final saw = engine.answerEvent(withEvent(missed, 'school_play'), 1);
      expect(saw.story.memories.keys, [sawPlayMemory]);
    });

    test('the clock never hurts a child at home', () {
      for (final e in engine.config.events.where(
        (e) => e.childFrom != null && e.childTo < 200,
      )) {
        for (final o in e.choices[e.lateChoice].outcomes) {
          expect(o.childHurt, lessThanOrEqualTo(0), reason: e.id);
        }
      }
    });

    test('what the child holds against you decides the wedding', () {
      GameState father(List<(String, int, int)> answers) {
        final s = at(6, age: 59);
        return s.copyWith(
          story: s.story.copyWith(
            flags: {kidsFlag, kidsGrownFlag},
            children: const [Child(name: 'Leo', isGirl: false)],
            nextEventMinute: 0,
            answers: [
              for (final (event, choice, outcome) in answers)
                (
                  event: event,
                  choice: choice,
                  outcome: outcome,
                  minute: 0,
                  child: 0,
                ),
            ],
          ),
        );
      }

      Set<String?> comes(GameState s) => {
        for (var seed = 0; seed < 300; seed++)
          engine.storyDay(s.copyWith(rngSeed: seed)).story.pendingEvent,
      };
      final good = father([('hospital_call', 1, 0), ('dog_bite', 0, 0)]);
      expect(engine.childResentment(good, 0), 2);
      expect(comes(good), contains('wedding_toast'));
      expect(comes(good), isNot(contains('not_invited')));
      final bad = father([('hospital_call', 0, 0), ('move_away', 0, 0)]);
      expect(engine.childResentment(bad, 0), 5);
      expect(comes(bad), contains('not_invited'));
      expect(
        comes(bad).intersection({'wedding_toast', 'child_job', 'grandchild'}),
        isEmpty,
      );
      expect(
        engine.storyHappinessPerDay(bad),
        lessThan(engine.storyHappinessPerDay(good)),
      );
      final alone = engine.answerEvent(withEvent(bad, 'not_invited'), 0);
      expect(alone.story.flags, contains(notInvitedFlag));
    });

    test('a missed play can cost half the joy of a grown child', () {
      const flags = {kidsFlag, kidsGrownFlag};
      final s = remembers(
        at(5, age: 58),
        missedPlayMemory,
        since: 40,
        flags: flags,
      );
      expect(comes(s), 'quiet_sunday');
      final missed = engine.storyDay(s);
      final cold = engine.answerEvent(
        missed.copyWith(
          story: missed.story.copyWith(
            answers: [
              (
                event: 'school_play',
                choice: 0,
                outcome: 0,
                minute: 0,
                child: 0,
              ),
            ],
          ),
        ),
        1,
      );
      expect(
        engine.storyHappinessPerDay(cold),
        engine.storyHappinessPerDay(missed) ~/ 2,
      );
    });

    test('she packs only after two promises, and takes a quarter', () {
      GameState promised(int times) => remembers(
        at(5, age: 40),
        promiseMemory,
        since: 35,
        times: times,
        flags: {partnerFlag},
      );
      expect(comes(promised(1)), isNot('suitcase'));
      expect(comes(promised(2)), 'suitcase');
      final s = engine.storyDay(promised(2));
      final alone = engine.answerEvent(s, 1);
      expect(engine.hasPartner(alone), isFalse);
      expect(alone.balance.cents, closeTo(s.balance.cents * 3 / 4, 1));
      // Letting her go at once hurts less than asking in vain.
      final left = engine.config.events
          .singleWhere((e) => e.id == 'suitcase')
          .choices;
      expect(
        left[1].outcomes.single.happiness,
        greaterThan(left[2].outcomes.last.happiness),
      );
      // A weekend for two in between clears the promises.
      final weekend = engine.answerEvent(withEvent(promised(1), 'argument'), 0);
      expect(weekend.story.memories, isEmpty);
    });

    test('the rival pays double, and is no bargain to buy back from', () {
      var s = at(6, age: 50);
      s = s.copyWith(
        story: s.story.copyWith(
          ventures: {'rental'},
          ventureSpent: const Money.dollars(1000000),
        ),
      );
      final usual = engine.ventureResale(s, 'rental');
      final price = engine.venturePrice(s, 'rental');
      final sold = engine.answerEvent(withEvent(s, 'rival_offer'), 0);
      expect(sold.story.ventures, isEmpty);
      expect(sold.balance, s.balance + usual.times(2));
      expect(engine.venturePrice(sold, 'rental'), price.times(3));
      final back = engine.buyVenture(
        sold.copyWith(balance: price.times(4)),
        'rental',
      );
      expect(engine.ventureResale(back, 'rental'), usual);
      expect(back.story.soldToRival, isNull);
    });

    test('the late moments wait for their age, a team and a business', () {
      Set<String?> late(GameState s) => {
        for (var seed = 0; seed < 200; seed++)
          engine
              .storyDay(
                s.copyWith(
                  rngSeed: seed,
                  story: s.story.copyWith(nextEventMinute: 0),
                ),
              )
              .story
              .pendingEvent,
      };
      const ids = {'right_hand', 'front_page', 'rival_offer', 'mother'};
      expect(late(at(5, age: 41)).intersection(ids), isEmpty);
      expect(late(at(4, age: 52)).intersection(ids), isEmpty);
      expect(late(at(5, age: 52)).intersection(ids), {'front_page', 'mother'});
    });

    test('an answer that costs more than the cash is closed', () {
      final s = withEvent(at(0, dollars: 0), 'broken_laptop');
      expect(engine.canChoose(s, engine.pendingEvent(s)!.choices[0]), isFalse);
      expect(() => engine.answerEvent(s, 0), throwsA(isA<GameRuleException>()));
      final slow = engine.answerEvent(s, 1);
      expect(slow.life.effects.single.kind, TimedEffectKind.tapLess);
      expect(
        engine.usualRatePerClick(slow),
        lessThan(engine.usualRatePerClick(s)),
      );
    });
  });

  group('retirement', () {
    test('needs the age and enough passive income', () {
      GameState owner(int age) {
        final s = at(6, age: age);
        return s.copyWith(story: s.story.copyWith(ventures: {'fund'}));
      }

      expect(engine.canRetire(owner(49)), isFalse);
      expect(engine.canRetire(at(6, age: 50)), isFalse);
      expect(engine.canRetire(owner(50)), isTrue);
      expect(engine.canRetire(at(6, age: 65)), isTrue);

      final done = engine.retire(owner(50));
      expect(done.isOver, isTrue);
      expect(engine.click(done), same(done));
      expect(engine.starsEarned(done), engine.starsEarned(owner(50)) + 2);
    });

    test('the next life keeps stars and store purchases', () {
      final s = at(
        6,
        age: 65,
      ).copyWith(perks: {'boss_cousin'}, grantedPurchases: {'p1'});
      final done = engine.retire(s);
      final stars = engine.starsEarned(done);
      final next = engine.nextLife(done, seed: 3);
      expect(next.story.legacyStars, stars);
      expect(next.perks, {'boss_cousin'});
      expect(next.grantedPurchases, {'p1'});
      expect(next.isOver, isFalse);
      expect(
        next.balance,
        engine.config.startingBalance + engine.config.cashPerStar.times(stars),
      );
      // It stops adding up at +50% per tap and $500.
      final last = engine.nextLife(
        done.copyWith(story: done.story.copyWith(legacyStars: 24)),
        seed: 3,
      );
      expect(engine.tapBonusPercent(last), 150);
      expect(
        last.balance,
        engine.config.startingBalance + const Money.dollars(500),
      );
      // Giving up a life earns nothing.
      expect(engine.nextLife(s, seed: 3).story.legacyStars, 0);
    });
  });

  test('everything survives saving', () {
    final s = at(5).copyWith(
      story: const StoryState(
        ventures: {'rental', 'bike'},
        flags: {partnerFlag},
        project: Project(
          size: ProjectSize.large,
          roleIndex: 3,
          workLeft: 1234,
          pay: Money.cents(999),
          untilMinute: 77,
        ),
        deal: Deal(risk: DealRisk.safe, stake: Money.cents(5), untilMinute: 88),
        pendingEvent: 'party',
        nextEventMinute: 5,
        eventLog: ['wallet', 'party'],
        projectsDone: 2,
        dealsWon: 3,
        dealsLost: 4,
        teamEarned: Money.cents(1),
        businessEarned: Money.cents(2),
        projectEarned: Money.cents(3),
        dealProfit: Money.cents(-4),
        ventureSpent: Money.cents(5),
        eventMoney: Money.cents(-6),
        legacyStars: 7,
        answers: [
          (event: 'wallet', choice: 1, outcome: 0, minute: 9, child: 1),
        ],
        memories: {loanMemory: (minute: 9, times: 2)},
        soldToRival: 'rental',
        years: [(age: 18, role: 0, worthCents: -5)],
        boughtAt: {'rental': 12},
        children: [
          Child(name: 'Mia', isGirl: true, born: 7),
          Child.unnamed(name: 'Leo', isGirl: false, born: 8),
        ],
        eventChild: 1,
      ),
    );
    final json =
        jsonDecode(jsonEncode(SaveCodec.encode(s))) as Map<String, Object?>;
    expect(SaveCodec.decode(json), s);
    // The format before this one had none of it.
    final old = {...json, 'v': 10}..remove('story');
    expect(SaveCodec.decode(old).story, const StoryState());
  });

  test('what happens when time is up never costs money', () {
    for (final e in const GameConfig().events) {
      expect(e.choices[e.lateChoice].costTaps, 0, reason: e.id);
    }
  });
}
