import 'child.dart';
import 'money.dart';
import 'scenario.dart';
import 'venture.dart';

/// A choice the life remembers: when it was last made, in game minutes, and
/// how many times.
typedef Memory = ({int minute, int times});

/// What the player answered to a life event: the event's id, the number of
/// the choice and of the outcome in `life_event.dart`, both from 0, and when,
/// in game minutes. New choices and outcomes go at the end of their lists, so
/// old answers keep their meaning. [child] is the number of the child it was
/// about in [StoryState.children]; null when it was about none of them.
typedef EventAnswer = ({
  String event,
  int choice,
  int outcome,
  int minute,
  int? child,
});

/// How a life stood when the player turned [age], for the pictures of a whole
/// life: the career role and the net worth in cents.
typedef YearNote = ({int age, int role, int worthCents});

/// Everything around the job: team, businesses, dreams, the project and
/// the deal running now, family, life events, and how the life ends.
final class StoryState {
  const StoryState({
    this.ventures = const {},
    this.flags = const {},
    this.project,
    this.deal,
    this.pendingEvent,
    this.nextEventMinute = 0,
    this.eventLog = const [],
    this.projectsDone = 0,
    this.dealsWon = 0,
    this.dealsLost = 0,
    this.teamEarned = Money.zero,
    this.businessEarned = Money.zero,
    this.projectEarned = Money.zero,
    this.dealProfit = Money.zero,
    this.ventureSpent = Money.zero,
    this.eventMoney = Money.zero,
    this.legacyStars = 0,
    this.awardsSeen = 0,
    this.retired = false,
    this.scenario = classicScenarioId,
    this.goalStatus = GoalStatus.open,
    this.goalDays = 0,
    this.goalsReached = const {},
    this.place,
    this.lastWorkMinute = 0,
    this.answers = const [],
    this.memories = const {},
    this.soldToRival,
    this.years = const [],
    this.boughtAt = const {},
    this.children = const [],
    this.eventChild,
  });

  /// Ventures owned, by id.
  final Set<String> ventures;

  /// Lasting facts about this life, such as having a partner. See
  /// `life_event.dart`.
  final Set<String> flags;

  final Project? project;
  final Deal? deal;

  /// The life event waiting for an answer, by id.
  final String? pendingEvent;

  /// The next event comes at this game minute, once the last is answered.
  final int nextEventMinute;

  /// Events answered, oldest first.
  final List<String> eventLog;

  final int projectsDone;
  final int dealsWon;
  final int dealsLost;

  /// Money by source, for the profile.
  final Money teamEarned;
  final Money businessEarned;
  final Money projectEarned;
  final Money dealProfit;
  final Money ventureSpent;

  /// What life events brought (or cost, if negative).
  final Money eventMoney;

  /// Stars earned in earlier lives; each makes this one a little easier.
  final int legacyStars;

  /// How many of this life's awards the player has seen in the list; more
  /// than that means a new one waits there.
  final int awardsSeen;

  /// Whether the player chose to stop working, which ends the game.
  final bool retired;

  /// The scenario of this life, by id. Null while a new life waits for the
  /// player to choose one.
  final String? scenario;

  /// How the scenario's goal stands, and the days counted toward it.
  final GoalStatus goalStatus;
  final int goalDays;

  /// Scenarios whose goal was reached, in this life or an earlier one.
  final Set<String> goalsReached;

  /// Where the player chose to live, by id; null until they choose. See
  /// `place.dart`.
  final String? place;

  /// When the player last tapped to work, in game minutes.
  final int lastWorkMinute;

  /// How every life event was answered, oldest first. Empty for the part of
  /// a life played before this was saved.
  final List<EventAnswer> answers;

  /// Choices that come back years later, by name.
  final Map<String, Memory> memories;

  /// The business a rival bought, by id. He sells it back only at a high
  /// price.
  final String? soldToRival;

  /// One note for every age, oldest first, from the first day on. Ages lived
  /// before this was saved are missing.
  final List<YearNote> years;

  /// When each venture was first bought, in game minutes, by id.
  final Map<String, int> boughtAt;

  /// The children, oldest first.
  final List<Child> children;

  /// The number of the child the waiting event is about.
  final int? eventChild;

  static const Object _keep = Object();

  StoryState copyWith({
    Set<String>? ventures,
    Set<String>? flags,
    Object? project = _keep,
    Object? deal = _keep,
    Object? pendingEvent = _keep,
    int? nextEventMinute,
    List<String>? eventLog,
    int? projectsDone,
    int? dealsWon,
    int? dealsLost,
    Money? teamEarned,
    Money? businessEarned,
    Money? projectEarned,
    Money? dealProfit,
    Money? ventureSpent,
    Money? eventMoney,
    int? legacyStars,
    int? awardsSeen,
    bool? retired,
    Object? scenario = _keep,
    GoalStatus? goalStatus,
    int? goalDays,
    Set<String>? goalsReached,
    Object? place = _keep,
    int? lastWorkMinute,
    List<EventAnswer>? answers,
    Map<String, Memory>? memories,
    Object? soldToRival = _keep,
    List<YearNote>? years,
    Map<String, int>? boughtAt,
    List<Child>? children,
    Object? eventChild = _keep,
  }) => StoryState(
    ventures: ventures != null ? Set.unmodifiable(ventures) : this.ventures,
    flags: flags != null ? Set.unmodifiable(flags) : this.flags,
    project: identical(project, _keep) ? this.project : project as Project?,
    deal: identical(deal, _keep) ? this.deal : deal as Deal?,
    pendingEvent: identical(pendingEvent, _keep)
        ? this.pendingEvent
        : pendingEvent as String?,
    nextEventMinute: nextEventMinute ?? this.nextEventMinute,
    eventLog: eventLog != null ? List.unmodifiable(eventLog) : this.eventLog,
    projectsDone: projectsDone ?? this.projectsDone,
    dealsWon: dealsWon ?? this.dealsWon,
    dealsLost: dealsLost ?? this.dealsLost,
    teamEarned: teamEarned ?? this.teamEarned,
    businessEarned: businessEarned ?? this.businessEarned,
    projectEarned: projectEarned ?? this.projectEarned,
    dealProfit: dealProfit ?? this.dealProfit,
    ventureSpent: ventureSpent ?? this.ventureSpent,
    eventMoney: eventMoney ?? this.eventMoney,
    legacyStars: legacyStars ?? this.legacyStars,
    awardsSeen: awardsSeen ?? this.awardsSeen,
    retired: retired ?? this.retired,
    scenario: identical(scenario, _keep) ? this.scenario : scenario as String?,
    goalStatus: goalStatus ?? this.goalStatus,
    goalDays: goalDays ?? this.goalDays,
    goalsReached: goalsReached != null
        ? Set.unmodifiable(goalsReached)
        : this.goalsReached,
    place: identical(place, _keep) ? this.place : place as String?,
    lastWorkMinute: lastWorkMinute ?? this.lastWorkMinute,
    answers: answers != null ? List.unmodifiable(answers) : this.answers,
    memories: memories != null ? Map.unmodifiable(memories) : this.memories,
    soldToRival: identical(soldToRival, _keep)
        ? this.soldToRival
        : soldToRival as String?,
    years: years != null ? List.unmodifiable(years) : this.years,
    boughtAt: boughtAt != null ? Map.unmodifiable(boughtAt) : this.boughtAt,
    children: children != null ? List.unmodifiable(children) : this.children,
    eventChild: identical(eventChild, _keep)
        ? this.eventChild
        : eventChild as int?,
  );

  List<Object?> get _scalars => [
    project,
    deal,
    pendingEvent,
    nextEventMinute,
    projectsDone,
    dealsWon,
    dealsLost,
    teamEarned,
    businessEarned,
    projectEarned,
    dealProfit,
    ventureSpent,
    eventMoney,
    legacyStars,
    awardsSeen,
    retired,
    scenario,
    goalStatus,
    goalDays,
    place,
    lastWorkMinute,
    soldToRival,
    eventChild,
  ];

  static bool _sameList(List<Object?> a, List<Object?> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static bool _sameMap(Map<String, Object> a, Map<String, Object> b) =>
      a.length == b.length && a.keys.every((k) => a[k] == b[k]);

  static bool _sameSet(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StoryState &&
          _sameSet(other.ventures, ventures) &&
          _sameSet(other.flags, flags) &&
          _sameSet(other.goalsReached, goalsReached) &&
          _sameList(other.eventLog, eventLog) &&
          _sameList(other.answers, answers) &&
          _sameList(other.children, children) &&
          _sameMap(other.memories, memories) &&
          _sameList(other.years, years) &&
          _sameMap(other.boughtAt, boughtAt) &&
          _sameList(other._scalars, _scalars);

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(ventures),
    Object.hashAllUnordered(flags),
    Object.hashAllUnordered(goalsReached),
    Object.hashAll(eventLog),
    Object.hashAll(answers),
    Object.hashAll(children),
    Object.hashAllUnordered(memories.keys),
    Object.hashAll(years),
    Object.hashAllUnordered(boughtAt.keys),
    Object.hashAll(_scalars),
  );
}
