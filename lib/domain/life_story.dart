import 'career.dart';
import 'game_engine.dart';
import 'game_state.dart';
import 'life.dart';
import 'life_deeds.dart';
import 'life_event.dart';
import 'money.dart';
import 'scenario_rules.dart';
import 'story_rules.dart';
import 'story_state.dart';
import 'venture.dart';

/// How a life ended.
enum LifeEnding { retired, health, prison, outOfTime, fallen }

/// One moment of a life: when, what happened, and how the player looked and
/// what they owned then.
typedef LifeMoment = ({
  int age,
  String role,
  String text,
  Money? worth,

  /// Above 0 for a good moment, below for a bad one.
  int mood,
});

/// One line of the report card, with a grade from A+ to F.
typedef LifeGrade = ({String subject, String reason, String grade});

/// A finished life as the player can share it: a headline, what they left
/// behind, and their best and worst decision. Everything in it comes from
/// the saved game.
final class LifeStory {
  const LifeStory({
    required this.ending,
    required this.startAge,
    required this.age,
    required this.role,
    required this.roleIndex,
    required this.worth,
    required this.rich,
    required this.title,
    required this.punchline,
    required this.family,
    required this.best,
    required this.worst,
    required this.moments,
    required this.grades,
    required this.comment,
    this.leftBehind = const [],
    this.neverGotTo = const [],
  });

  factory LifeStory.of(GameState s, GameEngine engine) =>
      _Teller(s, engine).tell();

  final LifeEnding ending;
  final int startAge;
  final int age;
  final String role;
  final int roleIndex;
  final Money worth;
  final bool rich;

  /// The headline: how it ended, and the line that hurts or warms.
  final String title;
  final String punchline;
  final String family;

  /// The best and the worst decision; null if there was none to speak of.
  final String? best;
  final String? worst;

  /// From the start to the end, three to six.
  final List<LifeMoment> moments;

  /// Empty for someone who died in a war: nobody grades that.
  final List<LifeGrade> grades;
  final String comment;

  /// For someone who died in a war, instead of grades: who and what he left,
  /// and what he had no time for.
  final List<String> leftBehind;
  final List<String> neverGotTo;
}

typedef _Told = ({Deed deed, int minute});

/// Reads the story of a life out of its saved game.
final class _Teller {
  _Teller(this.s, this.engine);

  final GameState s;
  final GameEngine engine;

  /// Today's net worth without inflation, in dollars.
  late final int _realWorth =
      engine.netWorth(s).cents / s.economy.priceFactor ~/ Money.centsPerDollar;

  late final int _age = engine.ageYears(s);

  static Deed? _deedOf(EventAnswer a) =>
      lifeDeeds[(a.event, a.choice, a.outcome)] ??
      lifeDeeds[(a.event, a.choice, null)];

  /// What the player did, worst first.
  late final List<_Told> _told = [
    for (final a in s.story.answers)
      if (_deedOf(a) case final deed?) (deed: deed, minute: a.minute),
  ]..sort((a, b) => a.deed.score.compareTo(b.deed.score));

  late final List<_Told> _chosen = [
    for (final t in _told)
      if (t.deed.chosen) t,
  ];

  late final bool _loved = engine.hasPartner(s);
  late final bool _father = s.story.flags.contains(kidsFlag);

  /// The child wants nothing to do with him any more.
  late final bool _resented = _father && engine.childResentment(s) >= 5;

  LifeStory tell() {
    final ending = _ending;
    final rich = _realWorth >= 10000000;
    final worst = _chosen.where((t) => t.deed.score < 0).firstOrNull?.deed;
    final best = _chosen.where((t) => t.deed.score > 0).lastOrNull?.deed;
    final punchline = _punchline(ending);
    return LifeStory(
      ending: ending,
      startAge: engine.startingAge(s),
      age: _age,
      role: engine.career(s).role.name,
      roleIndex: engine.roleIndex(s),
      worth: engine.netWorth(s),
      rich: rich,
      title: switch (ending) {
        LifeEnding.retired when rich => 'Retired rich.',
        LifeEnding.retired => 'Retired at $_age.',
        LifeEnding.health when rich => 'Died rich.',
        LifeEnding.health => 'Died at $_age.',
        LifeEnding.prison => 'Went to prison.',
        LifeEnding.outOfTime => 'Ran out of time.',
        LifeEnding.fallen => 'Sent to war.',
      },
      punchline: punchline,
      family: _family,
      best: best?.line ?? _biggestBuy,
      worst: worst?.line ?? _smallRegret,
      moments: _moments(ending),
      grades: ending == LifeEnding.fallen ? const [] : _grades(ending),
      comment: '$_career $punchline',
      leftBehind: ending == LifeEnding.fallen ? _leftBehind : const [],
      neverGotTo: ending == LifeEnding.fallen ? _neverGotTo : const [],
    );
  }

  LifeEnding get _ending {
    final flags = s.story.flags;
    if (s.story.retired) return LifeEnding.retired;
    if (flags.contains(prisonFlag)) return LifeEnding.prison;
    if (flags.contains(outOfTimeFlag)) return LifeEnding.outOfTime;
    if (flags.contains(fallenFlag)) return LifeEnding.fallen;
    return LifeEnding.health;
  }

  /// The worst thing worth a headline; without one, who was there at the end.
  String _punchline(LifeEnding ending) {
    if (ending == LifeEnding.fallen) return 'Never came home.';
    if (s.story.flags.contains(notInvitedFlag)) {
      return 'Not invited to the wedding.';
    }
    final bad = _chosen.where((t) => t.deed.headline != null).firstOrNull;
    if (bad != null && bad.deed.score <= -50) return bad.deed.headline!;
    final alone = !_loved && !_father;
    if (alone && ending != LifeEnding.health) {
      return ending == LifeEnding.prison
          ? 'Nobody visits.'
          : 'Nobody to share it with.';
    }
    if (bad != null) return bad.deed.headline!;
    return switch (ending) {
      LifeEnding.prison => 'Somebody still visits.',
      LifeEnding.health => alone ? 'All alone.' : 'Missed at home.',
      _ when _resented => 'The phone never rings.',
      _ when _loved && _father => 'And the family still calls.',
      _ when _loved => 'And still in love.',
      _ => 'And the phone still rings.',
    };
  }

  /// Some lives start married, without a wedding.
  bool get _married =>
      _loved &&
      (s.story.answers.any((a) => a.event == 'wedding' && a.choice < 2) ||
          _father && !s.story.eventLog.contains(childEventId));

  List<String> get _leftBehind {
    final things = _things.where((v) => v.id != 'orbit').toList()
      ..sort((a, b) => b.cost.compareTo(a.cost));
    final worth = engine.netWorth(s);
    return [
      'His parents',
      if (_loved) _married ? 'His wife' : 'His girlfriend',
      if (_father) 'His child',
      for (final v in things.take(_father ? 1 : 2)) _capital(_named(v)),
      if (worth > Money.zero) '${worth.formatCompact()} he will never spend',
    ];
  }

  List<String> get _neverGotTo => [
    'Turn ${(_age ~/ 10 + 1) * 10}',
    if (!_loved) 'Fall in love' else if (!_married) 'Marry her',
    _father ? 'See his child grow up' : 'Become a father',
    'Grow old',
  ];

  String get _family {
    if (!_loved && !_father) return 'Nobody';
    final people = [
      if (_loved) _married ? 'wife' : 'girlfriend',
      if (_father) 'child',
      if (s.story.eventLog.contains('grandchild')) 'grandchild',
    ];
    final text = people.length == 1
        ? 'a ${people.single}'
        : '${people.sublist(0, people.length - 1).join(', ')} '
              'and ${people.last}';
    return _capital(text);
  }

  Iterable<VentureSpec> get _things => engine.config.ventures.where(
    (v) => v.group != VentureGroup.team && s.story.ventures.contains(v.id),
  );

  VentureSpec? get _biggest => _things.fold(
    null,
    (best, v) => best == null || v.cost > best.cost ? v : best,
  );

  /// Stands in for the best decision of a life without one.
  String? get _biggestBuy => switch (_biggest) {
    final v? => 'Bought ${_named(v)}',
    null => null,
  };

  /// Stands in for the worst decision of a life without one.
  String? get _smallRegret =>
      s.stats.exhaustions < 100 || _ending == LifeEnding.fallen
      ? null
      : 'Worked until the energy ran out, '
            '${_grouped(s.stats.exhaustions)}x';

  /// What he owns now; a trip is over.
  String get _career => switch (_things
      .where((v) => v.id != 'orbit')
      .fold<VentureSpec?>(
        null,
        (best, v) => best == null || v.cost > best.cost ? v : best,
      )) {
    final v? when v.cost >= const Money.dollars(1000000) =>
      'Owns ${_named(v)}.',
    _ when engine.roleIndex(s) == 0 => 'A Trainee to the end.',
    _ => 'Made it to ${engine.career(s).role.name}.',
  };

  // The whole life -----------------------------------------------------------

  YearNote? _noteAt(int age) =>
      s.story.years.where((y) => y.age <= age).lastOrNull;

  LifeMoment _moment(int minute, String text, int mood) {
    final age = engine.ageAt(s, minute).floor();
    final note = _noteAt(age);
    return (
      age: age,
      role: careerLadder[note?.role ?? engine.roleIndex(s)].name,
      text: text,
      worth: note == null ? null : Money.cents(note.worthCents),
      mood: mood,
    );
  }

  List<LifeMoment> _moments(LifeEnding ending) {
    final start = engine.startingAge(s);
    // The weight says what is kept when there is too much to tell.
    final between = <({int weight, int minute, String text, int mood})>[
      for (final t in _told)
        (
          weight: t.deed.score.abs() + (t.deed.milestone ? 40 : 0),
          minute: t.minute,
          text: t.deed.line,
          mood: t.deed.score,
        ),
    ];
    final bought = [
      for (final v in _things)
        if (s.story.boughtAt[v.id] case final minute?) (v, minute),
    ]..sort((a, b) => b.$1.cost.compareTo(a.$1.cost));
    for (final (i, (v, minute)) in bought.take(3).indexed) {
      between.add((
        weight: 75 - 30 * i,
        minute: minute,
        text: 'Bought ${_named(v)}',
        mood: 40,
      ));
    }
    for (final (i, y) in s.story.years.indexed) {
      if (i == 0 || y.role == s.story.years[i - 1].role) continue;
      between.add((
        weight: 5 + y.role,
        minute: engine.minutesToAge(s, y.age),
        text: 'Made it to ${careerLadder[y.role].name}',
        mood: 40,
      ));
    }
    // The worst decision always belongs to it.
    final worst = _chosen.firstOrNull;
    int rank(({int weight, int minute, String text, int mood}) m) =>
        worst != null && worst.deed.score <= -30 && m.minute == worst.minute
        ? 1000
        : m.weight;
    between.sort((a, b) => rank(b).compareTo(rank(a)));
    // One moment for an age, and not only the sad ones.
    final kept = <({int weight, int minute, String text, int mood})>[];
    final ages = {start, _age};
    var sad = 0;
    for (final m in between) {
      if (kept.length == 4) break;
      if (m.mood < 0 && sad == 2) continue;
      if (kept.any((k) => k.text == m.text)) continue;
      if (!ages.add(engine.ageAt(s, m.minute).floor())) continue;
      if (m.mood < 0) sad++;
      kept.add(m);
    }
    kept.sort((a, b) => a.minute.compareTo(b.minute));
    final first = _noteAt(start);
    return [
      (
        age: start,
        role: careerLadder[first?.role ?? 0].name,
        text: 'Started as ${_an(careerLadder[first?.role ?? 0].name)}',
        worth: first == null ? null : Money.cents(first.worthCents),
        mood: 10,
      ),
      for (final m in kept) _moment(m.minute, m.text, m.mood),
      (
        age: _age,
        role: engine.career(s).role.name,
        text: switch (ending) {
          LifeEnding.retired when engine.isFree(s) => 'Retired, and free',
          LifeEnding.retired => 'Retired',
          LifeEnding.health => 'My health ran out',
          LifeEnding.prison => 'Went to prison for debt',
          LifeEnding.outOfTime => 'Ran out of time',
          LifeEnding.fallen => 'Sent to war. Never came home',
        },
        worth: engine.netWorth(s),
        mood: ending == LifeEnding.retired ? 50 : -50,
      ),
    ];
  }

  // The report card ----------------------------------------------------------

  static String _letter(int points) => switch (points) {
    >= 95 => 'A+',
    >= 80 => 'A',
    >= 60 => 'B',
    >= 40 => 'C',
    >= 20 => 'D',
    _ => 'F',
  };

  List<LifeGrade> _grades(LifeEnding ending) {
    final role = engine.roleIndex(s);
    final happiness = s.life.happiness ~/ lifePoint;
    final health = s.life.health ~/ lifePoint;
    return [
      (
        subject: 'Money',
        reason: '${engine.netWorth(s).formatCompact()} at $_age',
        grade: _letter(switch (_realWorth) {
          >= 100000000 => 100,
          >= 10000000 => 85,
          >= 1000000 => 65,
          >= 100000 => 45,
          >= 0 => 25,
          _ => 0,
        }),
      ),
      (
        subject: 'Career',
        reason: role == 0
            ? 'Trainee'
            : 'Made it to ${engine.career(s).role.name}',
        grade: _letter(const [0, 25, 45, 60, 65, 85, 100][role]),
      ),
      (
        subject: 'Happiness',
        reason: '$happiness of 100',
        grade: _letter(happiness),
      ),
      (
        subject: 'Health',
        reason: ending == LifeEnding.health ? 'Ran out' : '$health of 100',
        grade: _letter(health),
      ),
      (subject: 'Family', reason: _family, grade: _letter(_familyPoints)),
    ];
  }

  /// Having a family is not enough: what the child holds against him costs
  /// points, and so does every other bad choice.
  int get _familyPoints {
    var points =
        (_loved ? 35 : 0) + (_father ? 35 - 12 * engine.childResentment(s) : 0);
    for (final a in s.story.answers) {
      final deed = _deedOf(a);
      if (deed == null || !deed.family || !deed.chosen) continue;
      if (deed.score > 0) points += deed.score ~/ 12;
      if (deed.score < 0 && engine.hurtOf(a) == 0) points += deed.score ~/ 2;
    }
    return points;
  }

  // Words --------------------------------------------------------------------

  static String _capital(String text) =>
      text[0].toUpperCase() + text.substring(1);

  static String _an(String role) =>
      '${'AEIOU'.contains(role[0]) ? 'an' : 'a'} $role';

  /// Ventures inside a sentence: "a bank", not "Your own bank".
  static String _named(VentureSpec v) => switch (v.id) {
    'company' => 'a company',
    'product' => 'a second product',
    'city' => 'an office in a new city',
    'course_site' => 'an online course site',
    'vending' => 'vending machines',
    'storage' => 'a self-storage',
    'building' => 'an apartment building',
    'fund' => 'an investment fund',
    'global' => 'offices worldwide',
    'airline' => 'an airline',
    'rival' => 'the biggest rival',
    'network' => 'a TV network',
    'tower' => 'a tower',
    'car_brand' => 'an electric car brand',
    'bank' => 'a bank',
    'moon' => 'a hotel on the moon',
    'car' => 'a first car',
    'garden' => 'a garden',
    'charity' => 'a charity',
    'orbit' => 'a trip to orbit',
    _ => 'a ${v.name[0].toLowerCase()}${v.name.substring(1)}',
  };

  static String _grouped(int n) =>
      '$n'.replaceAllMapped(RegExp(r'(?<=\d)(?=(\d{3})+$)'), (_) => ',');
}
