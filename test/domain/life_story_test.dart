import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/domain/child.dart';
import 'package:tap_to_freedom/domain/game_engine.dart';
import 'package:tap_to_freedom/domain/game_state.dart';
import 'package:tap_to_freedom/domain/life_deeds.dart';
import 'package:tap_to_freedom/domain/life_event.dart';
import 'package:tap_to_freedom/domain/life_story.dart';
import 'package:tap_to_freedom/domain/money.dart';
import 'package:tap_to_freedom/domain/story_rules.dart';
import 'package:tap_to_freedom/domain/story_state.dart';

/// What the picture of a finished life says.
void main() {
  const engine = GameEngine();
  const family = {partnerFlag, kidsFlag};

  /// A life that ended by retiring at 65, with these answers at 40.
  GameState life({
    List<(String, int, int)> answers = const [],
    Set<String> flags = const {},
    int dollars = 20000000,
    bool retired = true,
    List<Child> children = const [],
    int? about,
  }) {
    final fresh = engine.newGame();
    final then = engine.minutesToAge(fresh, 40);
    return fresh.copyWith(
      balance: Money.dollars(dollars),
      elapsedMinutes: engine.minutesToAge(fresh, 65),
      story: StoryState(
        flags: flags,
        children: children,
        retired: retired,
        eventLog: [for (final a in answers) a.$1],
        answers: [
          for (final (i, a) in answers.indexed)
            (
              event: a.$1,
              choice: a.$2,
              outcome: a.$3,
              minute: then + i,
              child: about,
            ),
        ],
      ),
    );
  }

  LifeStory tell(GameState s) => LifeStory.of(s, engine);

  test('every deed is about an answer that exists, and fits its line', () {
    for (final MapEntry(key: (event, choice, outcome), value: deed)
        in lifeDeeds.entries) {
      final spec = engine.config.events.singleWhere((e) => e.id == event);
      expect(choice, lessThan(spec.choices.length), reason: event);
      expect(
        outcome ?? 0,
        lessThan(spec.choices[choice].outcomes.length),
        reason: event,
      );
      expect(deed.score, isNot(0), reason: event);
      final longest = deed.line.replaceAll('{kid}', 'daughter');
      expect(longest.length, lessThan(55), reason: longest);
      expect(longest, isNot(contains('{')));
      expect(deed.line, isNot(contains('partner')));
      expect(deed.headline?.length ?? 0, lessThan(28), reason: event);
    }
  });

  test('what hurt the child is never told as a good decision', () {
    for (final e in engine.config.events) {
      for (final (i, choice) in e.choices.indexed) {
        for (final (j, outcome) in choice.outcomes.indexed) {
          final deed = lifeDeeds[(e.id, i, j)] ?? lifeDeeds[(e.id, i, null)];
          if (outcome.childHurt > 0) {
            expect(deed?.score, isNegative, reason: '${e.id} $i $j');
          }
          if (outcome.childHurt < 0 && (deed?.chosen ?? false)) {
            expect(deed!.score, isPositive, reason: '${e.id} $i $j');
          }
        }
      }
    }
  });

  test('the worst decision is the worst one, not the last one', () {
    final story = tell(
      life(
        flags: family,
        answers: [
          ('wallet', 1, 0),
          ('mother', 2, 0),
          ('school_play', 0, 0),
          ('mayor', 0, 0),
          ('marathon', 0, 0),
        ],
      ),
    );
    expect(story.worst, lifeDeeds[('mother', 2, null)]!.line);
    expect(story.best, lifeDeeds[('mayor', 0, 0)]!.line);
    expect(story.title, 'Retired rich.');
    expect(story.punchline, 'Too busy for Mom.');
  });

  test('only what really happened is told', () {
    final none = tell(life(dollars: 5000));
    expect(none.title, 'Retired at 65.');
    expect(none.punchline, 'Nobody to share it with.');
    expect(none.family, 'Nobody');
    expect((none.best, none.worst), (null, null));
    // A good and a bad end of the same choice.
    expect(tell(life(answers: [('auction', 0, 1)])).best, isNull);
    expect(tell(life(answers: [('auction', 0, 0)])).worst, isNull);
  });

  test('the family is the one he has at the end', () {
    String of(Set<String> flags, List<(String, int, int)> answers) =>
        tell(life(flags: flags, answers: answers)).family;
    expect(of({partnerFlag}, [('meet', 0, 0)]), 'A girlfriend');
    expect(of({partnerFlag}, [('wedding', 1, 0)]), 'A wife');
    expect(
      of(family, [('wedding', 0, 0), (childEventId, 0, 0)]),
      'Wife and child',
    );
    // A young father starts married.
    expect(of(family, const []), 'Wife and child');
    // She left.
    expect(of({kidsFlag}, [(childEventId, 0, 0)]), 'A child');
    expect(
      of(family, [(childEventId, 0, 0), ('grandchild', 1, 0)]),
      'Girlfriend, child and grandchild',
    );
  });

  Child kid(String name, {bool girl = false}) =>
      Child(name: name, isGirl: girl);
  final sons = [kid('Leo'), kid('Max'), kid('Ben')];
  final mia = kid('Mia', girl: true);

  test('the children are counted, never named', () {
    String of(List<Child> children, {bool loved = true}) => tell(
      life(
        flags: loved ? family : {kidsFlag},
        children: children,
        answers: [('wedding', 0, 0), if (!loved) (childEventId, 0, 0)],
      ),
    ).family;
    expect(of([mia]), 'Wife and daughter');
    expect(of([mia], loved: false), 'A daughter');
    expect(of([sons[0], mia]), 'Wife, son and daughter');
    expect(of(sons, loved: false), '3 sons');
    expect(of([...sons, mia]), 'Wife and 4 children');
  });

  test('a decision says which child it was about, without the name', () {
    String? worst(List<Child> children, int about) => tell(
      life(
        flags: family,
        children: children,
        about: about,
        answers: [('open_diary', 0, 0)],
      ),
    ).worst;
    expect(worst([mia], 0), "Read my daughter's diary");
    expect(worst([mia, ...sons.take(2)], 1), "Read my older son's diary");
    expect(worst([mia, ...sons.take(2)], 2), "Read my younger son's diary");
    expect(worst(sons, 1), "Read my second son's diary");
    expect(worst(sons, 2), "Read my youngest son's diary");
  });

  test('one lost child among several is not hidden, nor is it all', () {
    LifeStory of(List<Child> children) => tell(
      life(
        flags: family,
        children: children,
        about: 0,
        answers: [
          ('wedding', 0, 0),
          ('hospital_call', 0, 0),
          ('wrong_love', 0, 1),
        ],
      ),
    );
    expect(of([mia]).grades.last.grade, 'F');
    final several = of([mia, ...sons]);
    expect(several.grades.last.grade, isIn(['D', 'F']));
    expect(several.worst, startsWith('Signed a contract during my daughter'));
  });

  test('being there for the family decides its grade', () {
    String grade(Set<String> flags, List<(String, int, int)> answers) =>
        tell(life(flags: flags, answers: answers)).grades.last.grade;
    expect(grade(const {}, const []), 'F');
    expect(
      grade(family, [('school_play', 1, 0), ('argument', 0, 0)]),
      isIn(['A', 'B']),
    );
    expect(
      grade(family, [('hospital_call', 0, 0), ('cover_story', 0, 0)]),
      'F',
    );
  });

  test('a child who breaks off contact makes the headline', () {
    final answers = [('school_play', 0, 0), ('hospital_call', 0, 0)];
    final story = tell(life(flags: family, answers: answers));
    expect(story.punchline, 'Late to the hospital.');
    expect(story.worst, "Signed a contract during my child's surgery");
    final wedding = tell(
      life(
        flags: {...family, notInvitedFlag},
        answers: [...answers, ('not_invited', 0, 0)],
      ),
    );
    expect(wedding.punchline, 'Not invited to the wedding.');
    final oneOfTwo = tell(
      life(
        flags: {...family, notInvitedFlag},
        children: [sons[0], mia],
        about: 1,
        answers: [('not_invited', 0, 0)],
      ),
    );
    expect(oneOfTwo.punchline, "Not invited to a daughter's wedding.");
    // The wedding is what came of it, not a decision.
    expect(wedding.worst, story.worst);
  });

  test('a war death is told plainly and never graded', () {
    final story = tell(
      life(flags: {fallenFlag}, retired: false, answers: [('wallet', 1, 0)]),
    );
    expect(
      '${story.title} ${story.punchline}',
      'Sent to war. Never came home.',
    );
    expect(story.grades, isEmpty);
    expect(story.leftBehind.first, 'His parents');
    expect(story.neverGotTo, [
      'Turn 70',
      'Fall in love',
      'Become a father',
      'Grow old',
    ]);
    final father = tell(life(flags: {...family, fallenFlag}, retired: false));
    expect(father.leftBehind.take(3), ['His parents', 'His wife', 'His child']);
    expect(father.neverGotTo, contains('See his child grow up'));
    final ofFour = tell(
      life(
        flags: {...family, fallenFlag},
        retired: false,
        children: [for (final s in sons) s, mia],
      ),
    );
    expect(ofFour.leftBehind, contains('His 4 children'));
    // They are all grown up.
    expect(ofFour.neverGotTo.join(), isNot(contains('grow up')));
    // Everyone else gets grades instead.
    expect(tell(life()).leftBehind, isEmpty);
  });

  test('being sent to war and coming home is no decision', () {
    final story = tell(life(answers: [(deployedEventId, 0, 0)]));
    expect(story.worst, isNull);
    expect(
      story.moments.map((m) => m.text),
      contains(lifeDeeds[(deployedEventId, 0, 0)]!.line),
    );
  });

  test('every birthday notes the job and the net worth once', () {
    final fresh = engine.newGame();
    var s = fresh.copyWith(balance: const Money.dollars(1000000));
    s = engine.advance(s, engine.minutesToAge(fresh, 21));
    expect([for (final y in s.story.years) y.age], [18, 19, 20, 21]);
    expect(s.story.years.last.worthCents, greaterThan(0));
    final story = tell(s.copyWith(story: s.story.copyWith(retired: true)));
    expect(story.moments.first.worth, isNotNull);
    expect(story.moments.last.age, 21);
  });

  test('a business keeps the day it was first bought', () {
    const id = 'bike';
    final rich = engine.newGame().copyWith(
      balance: const Money.dollars(1000000),
      elapsedMinutes: 7,
      upgradeLevels: {
        for (final u in engine.config.upgrades)
          if (u.unlockRoleIndex < 3) u.id: u.maxLevel!,
      },
    );
    expect(engine.buyVenture(rich, id).story.boughtAt, {id: 7});
  });

  test('an old save without answers still has a story', () {
    final s = life();
    final story = tell(s);
    expect(story.moments, hasLength(2));
    expect(story.moments.first.worth, isNull);
  });
}
