import 'booster.dart';
import 'child.dart';

/// Lasting facts events can set.
const String partnerFlag = 'partner';
const String kidsFlag = 'kids';

/// Set in lives from before every child had its own age: it has moved out.
const String kidsGrownFlag = 'kids_grown';
const String generatorFlag = 'generator';

/// Set when the player died at the front. It ends the life.
const String fallenFlag = 'fallen';

/// Set when the player was in debt for too long and went to prison. It ends
/// the life.
const String prisonFlag = 'prison';

/// Set when the scenario's goal was not reached in time. It ends the life.
/// Lives that missed their goal before this rule do not have it and go on.
const String outOfTimeFlag = 'out_of_time';

/// Set when the grown child married without inviting the player.
const String notInvitedFlag = 'not_invited';

/// Choices the life remembers, because they come back years later. See
/// `later_events.dart`.
const String missedPlayMemory = 'missed_play';
const String sawPlayMemory = 'saw_play';
const String loanMemory = 'loan';
const String refusedLoanMemory = 'refused_loan';
const String ignoredDoctorMemory = 'ignored_doctor';
const String promiseMemory = 'promise';
const String walletReturnedMemory = 'wallet_returned';
const String walletKeptMemory = 'wallet_kept';
const String loyalMemory = 'loyal';
const String puppyMemory = 'puppy';
const String studentTimeMemory = 'student_time';
const String studentCheckMemory = 'student_check';

/// The facts that end a life.
const Set<String> endingFlags = {fallenFlag, prisonFlag, outOfTimeFlag};

/// The event that sends the player to the front.
const String deployedEventId = 'deployed';

/// One way an answer can turn out.
final class EventOutcome {
  const EventOutcome(
    this.text, {
    this.weight = 1,
    this.taps = 0,
    this.happiness = 0,
    this.health = 0,
    this.energy = 0,
    this.effect,
    this.effectPercent = 0,
    this.effectDays = 0,
    this.addFlag,
    this.removeFlag,
    this.remember,
    this.forget = const {},
    this.cashPercent = 0,
    this.sellsBusinessAt = 0,
    this.childHurt = 0,
    this.newChild = false,
    this.right,
    this.wrong,
  });

  /// What happened, for the player.
  final String text;

  /// How likely it is next to the choice's other outcomes.
  final int weight;

  /// Money won or lost, in taps of work at today's pay. A loss never takes
  /// more than the cash the player has.
  final int taps;

  /// Points gained or lost at once.
  final int happiness;
  final int health;
  final int energy;

  /// An effect that lasts for [effectDays].
  final TimedEffectKind? effect;
  final int effectPercent;
  final int effectDays;

  final String? addFlag;
  final String? removeFlag;

  /// A choice the life remembers from now on, and those it forgets.
  final String? remember;
  final Set<String> forget;

  /// A part of all cash won or lost.
  final int cashPercent;

  /// Sells the biggest business, for this percentage of its usual price.
  /// 0 sells nothing.
  final int sellsBusinessAt;

  /// How much it hurts the child, from 1 to 3, or how much it makes up for
  /// (below 0). The sum over a life is [StoryRules.childResentment].
  final int childHurt;

  /// A child is born.
  final bool newChild;

  /// Why the choice was right from one side and wrong from the other. Only
  /// for hard choices: both or none.
  final String? right;
  final String? wrong;
}

final class EventChoice {
  const EventChoice(this.label, this.outcomes, {this.costTaps = 0});

  final String label;
  final List<EventOutcome> outcomes;

  /// The price, in taps of work at today's pay, known before choosing.
  final int costTaps;
}

/// Whether an event is good or bad news when it comes. Most are neither
/// until the player has chosen.
enum EventMood { good, bad, unclear }

enum ChildMilestone { leavesHome, wedding, grandchild }

/// Something that happens in life and asks for a decision. Every event has
/// at least one choice that costs nothing.
final class LifeEventSpec {
  const LifeEventSpec({
    required this.id,
    required this.title,
    required this.text,
    required this.choices,
    this.mood = EventMood.unclear,
    this.minRole = 0,
    this.maxRole = 200,
    this.minAge = 0,
    this.maxAge = 200,
    this.needs = const [],
    this.without = const [],
    this.once = false,
    this.soon = false,
    this.urgent = false,
    this.childFrom,
    this.childTo = 200,
    this.often = false,
    this.minHurt = 0,
    this.maxHurt,
    this.daughterOnly = false,
    this.milestone,
    this.onlyCalled = false,
    this.mayComeBack = false,
    this.recalls,
    this.recallTimes = 1,
    this.yearsLater = 0,
    this.repeatGap,
    this.needsTeam = false,
    this.needsBusiness = false,
    this.notAfter,
  });

  /// Stable id stored in save files. Never change it once released.
  final String id;

  /// The texts of events and answers may name the child: see [Child.tell].
  final String title;
  final String text;
  final List<EventChoice> choices;
  final EventMood mood;

  /// The answer that happens by itself when time is up: the last free one.
  int get lateChoice => choices.lastIndexWhere((c) => c.costTaps == 0);

  /// When it can happen: in these roles and in this age range, with every
  /// flag of [needs] and none of [without].
  final int minRole;
  final int maxRole;
  final int minAge;
  final int maxAge;
  final List<String> needs;
  final List<String> without;

  /// Happens at most once a life.
  final bool once;

  /// Part of the family story: comes up much more often than others, so
  /// it is not missed.
  final bool soon;

  /// Comes before all others whenever it can happen, and again each time.
  final bool urgent;

  /// Is about a child from this age, up to [childTo]. Null: about none.
  final int? childFrom;
  final int childTo;

  /// Comes up more often than others, so a life has several of its kind.
  final bool often;

  /// How much the child must hold against the player, and at most may.
  final int minHurt;
  final int? maxHurt;

  final bool daughterOnly;

  /// A step in the child's life that comes once for every child, whichever
  /// event tells of it: it does not marry twice.
  final ChildMilestone? milestone;

  /// Never comes by chance; the rules bring it.
  final bool onlyCalled;

  /// Warns that a choice made here may come back years later.
  final bool mayComeBack;

  /// The remembered choice this event is about. It comes before all but
  /// urgent events once the choice was made [recallTimes] times and
  /// [yearsLater] years have passed; then the life forgets the choice.
  final String? recalls;
  final int recallTimes;
  final int yearsLater;

  /// How many other events come before it can happen again; null means
  /// as usual.
  final int? repeatGap;

  /// Needs someone in the team, or a business that can be sold.
  final bool needsTeam;
  final bool needsBusiness;

  /// The event after which this one makes no sense any more.
  final String? notAfter;
}

/// Having a child: comes by chance, and whenever the player asks for it.
const String childEventId = 'child';

/// Having another one: only when the player asks for it.
const String anotherChildEventId = 'another_child';

const _more = TimedEffectKind.tapMore;
const _less = TimedEffectKind.tapLess;

const List<LifeEventSpec> defaultEvents = [
  LifeEventSpec(
    id: 'wallet',
    title: 'A lost wallet',
    text: 'There is a wallet on the bus seat, full of cash. No one is looking.',
    choices: [
      EventChoice('Find the owner', [
        EventOutcome(
          'The owner cries with relief and buys you dinner.',
          happiness: 8,
          remember: walletReturnedMemory,
          forget: {walletKeptMemory},
        ),
        EventOutcome(
          'The owner insists on a reward.',
          taps: 25,
          happiness: 5,
          remember: walletReturnedMemory,
          forget: {walletKeptMemory},
        ),
      ]),
      EventChoice('Keep the cash', [
        EventOutcome(
          'Easy money. You sleep badly.',
          taps: 50,
          happiness: -8,
          remember: walletKeptMemory,
          forget: {walletReturnedMemory},
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'party',
    mood: EventMood.good,
    title: 'Party next door',
    text: 'Music, laughter and the smell of pizza. You are invited.',
    maxAge: 35,
    choices: [
      EventChoice('Go!', [
        EventOutcome(
          'Best night in months. Tomorrow will hurt.',
          happiness: 10,
          energy: -50,
        ),
      ]),
      // 4 to 8 hours, each as likely; more sleep, more energy.
      EventChoice('Try to sleep instead', [
        EventOutcome(
          'You slept 4 hours. The bass came through the wall until three.',
          happiness: -3,
          energy: 20,
        ),
        EventOutcome(
          'You slept 5 hours. They know one song, and now you do too.',
          happiness: -1,
          energy: 30,
        ),
        EventOutcome(
          'You slept 6 hours. Somebody finally found the volume button.',
          energy: 40,
        ),
        EventOutcome(
          'You slept 7 hours. The earplugs did their job.',
          energy: 50,
        ),
        EventOutcome(
          'You slept 8 hours. You wake up fresh. Your neighbors do not.',
          energy: 60,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'broken_laptop',
    mood: EventMood.bad,
    title: 'Coffee on the keyboard',
    text: 'Your computer makes a sound computers should not make.',
    choices: [
      EventChoice('Get it repaired', costTaps: 40, [
        EventOutcome('As good as new, and it smells of mocha.', happiness: 2),
      ]),
      EventChoice('Work around it', [
        EventOutcome(
          'The letter E is gone. Work is slow for two months.',
          effect: _less,
          effectPercent: 15,
          effectDays: 60,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'friend_loan',
    mayComeBack: true,
    once: true,
    title: 'A friend needs money',
    text: 'An old friend asks for a loan to open a food truck.',
    choices: [
      EventChoice('Lend it', costTaps: 80, [
        EventOutcome(
          'He hugs you and drives off. The truck makes a strange noise.',
          happiness: 4,
          remember: loanMemory,
          right: 'You believed in him when nobody else did.',
          wrong: 'A friend who owes you money may stop calling.',
        ),
      ]),
      EventChoice('Help on weekends instead', [
        EventOutcome(
          'You serve tacos and laugh a lot.',
          happiness: 5,
          energy: -40,
        ),
      ]),
      EventChoice('Say no', [
        EventOutcome(
          'An awkward silence follows.',
          happiness: -3,
          remember: refusedLoanMemory,
          right: 'Money between friends often ends the friendship.',
          wrong: 'He thought you were the one he could ask.',
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'overtime',
    title: 'A big push at work',
    text: 'The boss asks who can stay late for the next two months.',
    // Nobody asks a partner in the firm to stay late.
    maxRole: 3,
    choices: [
      EventChoice('Count me in', [
        EventOutcome(
          'Overtime pay, and too many instant noodles.',
          happiness: -6,
          health: -1,
          effect: _more,
          effectPercent: 25,
          effectDays: 60,
        ),
      ]),
      EventChoice('I have a life', [
        EventOutcome('You go home on time and feel good.', happiness: 4),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'viral',
    mood: EventMood.good,
    title: 'Your post went viral',
    text: 'Two million people read what you wrote at 2 in the morning.',
    minRole: 1,
    choices: [
      EventChoice('Sell something quickly', [
        EventOutcome('Mugs. You sold mugs.', taps: 90, weight: 2),
        EventOutcome('The mugs had a typo.', happiness: -5),
      ]),
      EventChoice('Answer the comments', [
        EventOutcome(
          'You made a name for yourself. Better work comes in.',
          effect: _more,
          effectPercent: 15,
          effectDays: 90,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'marathon',
    title: 'City marathon',
    text: 'A colleague signed you up. "It will be fun."',
    minAge: 19,
    maxAge: 60,
    choices: [
      EventChoice('Train and run it', costTaps: 20, [
        EventOutcome(
          'You finish! Not first. But you finish.',
          happiness: 9,
          health: 3,
          energy: -60,
          weight: 3,
        ),
        EventOutcome(
          'Your knee gives up at kilometer 30.',
          happiness: -4,
          health: -2,
        ),
      ]),
      EventChoice('Hold the water bottles', [
        EventOutcome('You cheer until you lose your voice.', happiness: 3),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'headhunter',
    title: 'A headhunter calls',
    text: 'Another company offers more money and a plant for your desk.',
    minRole: 2,
    maxRole: 3,
    choices: [
      EventChoice('Use it to ask for a raise', [
        EventOutcome(
          'It works. Your pay is better for months.',
          effect: _more,
          effectPercent: 20,
          effectDays: 150,
          weight: 3,
        ),
        EventOutcome(
          'Your boss is offended. Dull tasks for a while.',
          effect: _less,
          effectPercent: 10,
          effectDays: 90,
          weight: 2,
        ),
      ]),
      EventChoice('Stay loyal', [
        EventOutcome(
          'Your boss hears about it and smiles.',
          happiness: 5,
          remember: loyalMemory,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'burnout',
    mood: EventMood.bad,
    title: 'Running on empty',
    text: 'You stare at the screen and cannot remember what day it is.',
    minRole: 2,
    choices: [
      EventChoice('Take a week off', costTaps: 60, [
        EventOutcome(
          'You read a whole book. You feel human again.',
          happiness: 10,
          energy: 100,
        ),
      ]),
      EventChoice('Push through', [
        EventOutcome(
          'It passes, but it takes something with it.',
          happiness: -8,
          health: -2,
          weight: 2,
        ),
        EventOutcome("A good night's sleep was enough.", energy: 60),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'recession',
    mood: EventMood.bad,
    title: 'Recession',
    text: 'Companies close, clients wait and everyone is nervous.',
    minRole: 3,
    choices: [
      EventChoice('Learn something new', costTaps: 120, [
        EventOutcome(
          'When business returns, you are ahead of everyone.',
          effect: _more,
          effectPercent: 20,
          effectDays: 250,
        ),
      ]),
      EventChoice('Cut costs and wait', [
        EventOutcome(
          'Half a year of smaller checks.',
          effect: _less,
          effectPercent: 30,
          effectDays: 180,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'audit',
    mood: EventMood.bad,
    title: 'Tax audit',
    text: 'A polite letter asks for seven years of receipts.',
    minRole: 3,
    choices: [
      EventChoice('Hire an accountant', costTaps: 120, [
        EventOutcome(
          'The accountant even found a mistake in your favor.',
          taps: 60,
          happiness: 3,
        ),
      ]),
      EventChoice('Do it yourself', [
        EventOutcome('Every receipt was in a shoebox. Phew.', energy: -50),
        EventOutcome('You forgot one year. There is a fine.', taps: -130),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'inheritance',
    title: 'A box from a great-aunt',
    text: 'You met her twice. She left you a dusty painting.',
    minAge: 28,
    once: true,
    choices: [
      EventChoice('Have it valued', costTaps: 15, [
        EventOutcome('The frame is worth more than the art.', taps: 60),
        EventOutcome('It is a lost original!', taps: 500),
      ]),
      EventChoice('Hang it up', [
        EventOutcome('It makes the room warmer.', happiness: 8),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'volunteer',
    title: 'The shelter needs hands',
    text: 'Forty dogs, two volunteers.',
    choices: [
      EventChoice('Spend your weekends there', [
        EventOutcome(
          'You come home covered in fur and very happy.',
          happiness: 9,
          energy: -50,
        ),
      ]),
      EventChoice('Donate', costTaps: 40, [
        EventOutcome(
          'They named a puppy after you.',
          happiness: 6,
          remember: puppyMemory,
        ),
      ]),
      EventChoice('Not now', [EventOutcome('Maybe next time.')]),
    ],
  ),
  LifeEventSpec(
    id: 'reunion',
    title: 'Class reunion',
    text: 'Everyone will ask what you do now.',
    minAge: 32,
    choices: [
      EventChoice('Go and be honest', [
        EventOutcome(
          'Nobody cares about jobs. You dance until two.',
          happiness: 7,
          energy: -30,
        ),
        EventOutcome(
          'You meet someone who needs exactly what you do.',
          taps: 150,
          happiness: 3,
          energy: -30,
        ),
      ]),
      EventChoice('Skip it', [
        EventOutcome(
          'You look at the photos online and go to bed early.',
          energy: 40,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'storm',
    mood: EventMood.bad,
    title: 'Storm damage',
    text: 'Half a tree is in your living room.',
    minRole: 2,
    choices: [
      EventChoice('Repair it properly', costTaps: 100, [
        EventOutcome('New windows. It is even cozier now.', happiness: 3),
      ]),
      EventChoice('Tape and hope', [
        EventOutcome('It holds! Mostly.', happiness: -3),
        EventOutcome('It does not hold.', taps: -170, happiness: -4),
      ]),
    ],
  ),
  // Love and family.
  LifeEventSpec(
    id: 'meet',
    mood: EventMood.good,
    title: 'The woman at the coffee shop',
    text: 'She reaches for the same cup as you, and you both laugh.',
    minRole: 1,
    without: [partnerFlag],
    choices: [
      EventChoice('Ask her out', costTaps: 15, [
        EventOutcome(
          'She says yes. One coffee becomes a hundred.',
          happiness: 12,
          addFlag: partnerFlag,
          weight: 3,
        ),
        EventOutcome('No spark, but a nice evening.', happiness: 2),
      ]),
      EventChoice('Smile and go back to work', [
        EventOutcome('You think about her for a week.', happiness: -2),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'meet_dog',
    mood: EventMood.good,
    title: 'Her dog likes you',
    text: 'A golden retriever runs off with your sandwich. She runs after the dog.',
    minRole: 1,
    without: [partnerFlag],
    choices: [
      EventChoice('Share what is left', [
        EventOutcome(
          'You share the sandwich, then dinner, then everything.',
          happiness: 12,
          addFlag: partnerFlag,
          weight: 3,
        ),
        EventOutcome('The dog was the friendly one.', happiness: 2),
      ]),
      EventChoice('Buy a new sandwich', [
        EventOutcome('It tastes a little lonely.', happiness: -2),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'meet_train',
    mood: EventMood.good,
    title: 'The last train home',
    text: 'It is late, the train is empty, and she is reading your favorite book.',
    minRole: 1,
    without: [partnerFlag],
    choices: [
      EventChoice('Ask how she likes it', [
        EventOutcome(
          'You both miss your stop.',
          happiness: 12,
          addFlag: partnerFlag,
          weight: 3,
        ),
        EventOutcome('She hates it. She has a point.', happiness: 2),
      ]),
      EventChoice('Look out of the window', [
        EventOutcome('She gets off one stop before yours.', happiness: -2),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'meet_wrong_number',
    mood: EventMood.good,
    title: 'Wrong number',
    text:
        'Your upstairs neighbor writes: "I made too much lasagna, come up!" '
        'It was meant for her sister.',
    minRole: 1,
    without: [partnerFlag],
    choices: [
      EventChoice('Write back: I like lasagna', costTaps: 10, [
        EventOutcome(
          'It is very good lasagna. So is she.',
          happiness: 12,
          addFlag: partnerFlag,
          weight: 3,
        ),
        EventOutcome('Her sister got there first.', happiness: 2),
      ]),
      EventChoice('Tell her it is a wrong number', [
        EventOutcome('You eat noodles and think of lasagna.', happiness: -2),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'meet_dance',
    mood: EventMood.good,
    title: 'Two left feet',
    text: 'Your friends signed you up for a dance class. She has nobody to dance with.',
    minRole: 1,
    without: [partnerFlag],
    choices: [
      EventChoice('Take her hand', costTaps: 20, [
        EventOutcome(
          'You step on her feet all evening. She comes back next week.',
          happiness: 12,
          addFlag: partnerFlag,
          weight: 3,
        ),
        EventOutcome('You learn two steps and one name.', happiness: 2),
      ]),
      EventChoice('Watch from the bar', [
        EventOutcome('Everyone else is having fun.', happiness: -2),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'wedding',
    mood: EventMood.good,
    title: 'Shall we get married?',
    text: 'She says you asked first. You remember it differently.',
    minAge: 23,
    soon: true,
    needs: [partnerFlag],
    once: true,
    choices: [
      EventChoice('A big wedding', costTaps: 400, [
        EventOutcome('Two hundred guests and one lost shoe.', happiness: 25),
      ]),
      EventChoice('Just us and two friends', costTaps: 40, [
        EventOutcome('Small, sunny and perfect.', happiness: 18),
      ]),
      EventChoice('We are fine as we are', [
        EventOutcome('She takes your hand. That is enough.', happiness: 4),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'argument',
    mood: EventMood.bad,
    mayComeBack: true,
    repeatGap: 5,
    title: 'You work too much',
    text: 'She ate dinner without you again.',
    needs: [partnerFlag],
    choices: [
      EventChoice('Plan a weekend for two', costTaps: 50, [
        EventOutcome(
          'Phones off. You remember why you fell for her.',
          happiness: 9,
          forget: {promiseMemory},
        ),
      ]),
      EventChoice('Promise to do better', [
        EventOutcome(
          'You mean it, and she can tell.',
          happiness: 2,
          weight: 2,
          remember: promiseMemory,
        ),
        EventOutcome(
          'She has heard that before.',
          happiness: -7,
          remember: promiseMemory,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: childEventId,
    title: 'Room for one more?',
    text: 'The two of you talk about having a child, and the tea goes cold.',
    minAge: 24,
    maxAge: 35,
    needs: [partnerFlag],
    without: [kidsFlag],
    choices: [
      EventChoice('Yes!', [
        EventOutcome(
          'Ten tiny fingers. Nothing is the same.',
          newChild: true,
          happiness: 20,
          energy: -80,
          addFlag: kidsFlag,
        ),
      ]),
      EventChoice('Not now', [EventOutcome('She smiles and makes fresh tea.')]),
    ],
  ),
  LifeEventSpec(
    id: anotherChildEventId,
    onlyCalled: true,
    title: 'One more?',
    text: 'It is loud at home. The two of you wonder if it should get louder.',
    needs: [partnerFlag, kidsFlag],
    choices: [
      EventChoice('Yes!', [
        EventOutcome(
          'Ten more tiny fingers. You had almost learned to sleep again.',
          newChild: true,
          happiness: 15,
          energy: -80,
        ),
      ]),
      EventChoice('Not now', [
        EventOutcome('You count the beds. There are enough for now.'),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'school',
    title: 'Which school?',
    text:
        '{Name} needs a new school. One is around the corner. The other has a '
        'robotics lab.',
    childFrom: 6,
    childTo: 12,
    soon: true,
    needs: [kidsFlag],
    once: true,
    choices: [
      EventChoice('The robotics lab', costTaps: 350, [
        EventOutcome('A robot now brings you socks.', happiness: 14),
      ]),
      EventChoice('Around the corner', [
        EventOutcome('Friends next door and no traffic.', happiness: 7),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'school_play',
    mayComeBack: true,
    title: 'The school play',
    text: '{Name} is Tree Number Two. It clashes with a meeting.',
    childFrom: 6,
    childTo: 12,
    soon: true,
    needs: [kidsFlag],
    choices: [
      EventChoice('Take the meeting', [
        EventOutcome(
          'The client signs. The tree looked for you.',
          taps: 130,
          happiness: -9,
          remember: missedPlayMemory,
          forget: {sawPlayMemory},
          childHurt: 1,
          right: 'One good client feeds the family for months.',
          wrong: 'There is only one front row, and your seat was empty.',
        ),
      ]),
      EventChoice('Front row, of course', [
        EventOutcome(
          'The best tree the world has seen.',
          happiness: 9,
          effect: _less,
          effectPercent: 5,
          effectDays: 20,
          remember: sawPlayMemory,
          forget: {missedPlayMemory},
          childHurt: -1,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'kids_leave',
    // At once, so it does not wait for other events for years.
    urgent: true,
    maxHurt: 4,
    mood: EventMood.bad,
    title: 'An empty room',
    text: 'The last box is in the car. {Name} waves all the way to the corner.',
    childFrom: 20,
    needs: [kidsFlag],
    without: [kidsGrownFlag],
    milestone: ChildMilestone.leavesHome,
    choices: [
      EventChoice('Help with the first rent', costTaps: 250, [
        EventOutcome(
          'You remember who helped you when you started.',
          happiness: 15,
        ),
      ]),
      EventChoice('Wave back', [
        EventOutcome(
          'One plate fewer at dinner. The phone rings on Sundays.',
          happiness: 3,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'grandchild',
    milestone: ChildMilestone.grandchild,
    maxHurt: 4,
    mood: EventMood.good,
    title: 'A very small visitor',
    text:
        '{Name} puts a baby in your arms. You are a grandfather, and the baby '
        'already has your nose.',
    childFrom: 28,
    soon: true,
    needs: [kidsFlag],
    once: true,
    choices: [
      EventChoice('Open a savings account for the baby', costTaps: 300, [
        EventOutcome('You will get a thank-you in 18 years.', happiness: 22),
      ]),
      EventChoice('Build a wooden train', [
        EventOutcome('It falls apart. The baby loves it.', happiness: 16),
      ]),
    ],
  ),
  // Later in life.
  LifeEventSpec(
    id: 'partnership',
    title: 'An offer from an old colleague',
    text: 'He is starting something new and wants you in.',
    minRole: 4,
    choices: [
      EventChoice('Put money in', costTaps: 250, [
        EventOutcome('It takes off.', taps: 560, happiness: 5),
        EventOutcome('It runs out of money by spring.', happiness: -5),
      ]),
      EventChoice('Give advice for free', [
        EventOutcome('He thanks you in every interview.', happiness: 6),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'interview',
    title: 'A journalist calls',
    text: 'They want to write about "the man behind the money".',
    minRole: 5,
    choices: [
      EventChoice('Tell everything', [
        EventOutcome(
          'Readers love it. Doors open.',
          effect: _more,
          effectPercent: 15,
          effectDays: 200,
          weight: 2,
        ),
        EventOutcome('The paper quotes the wrong sentence.', happiness: -7),
      ]),
      EventChoice('No comment', [
        EventOutcome('You keep your peace and quiet.', happiness: 3),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'health_scare',
    mood: EventMood.bad,
    mayComeBack: true,
    title: 'The doctor frowns',
    text: '"We should look at this more closely."',
    minAge: 45,
    choices: [
      EventChoice('The best clinic there is', costTaps: 350, [
        EventOutcome(
          'Caught early. You feel ten years younger.',
          health: 9,
          forget: {ignoredDoctorMemory},
        ),
      ]),
      EventChoice('The usual treatment', costTaps: 80, [
        EventOutcome(
          'Slow, but it works.',
          health: 3,
          forget: {ignoredDoctorMemory},
        ),
      ]),
      EventChoice('It will pass', [
        EventOutcome(
          'It goes quiet. You get tired a little sooner.',
          health: -4,
          remember: ignoredDoctorMemory,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'young_founder',
    title: 'Someone like you, once',
    text: r'A student with $100 and a big plan asks for ten minutes.',
    minAge: 50,
    choices: [
      EventChoice('Give him an afternoon', [
        EventOutcome(
          'He writes down every word.',
          happiness: 10,
          energy: -30,
          remember: studentTimeMemory,
        ),
      ]),
      EventChoice('Give him a check', costTaps: 200, [
        EventOutcome(
          'He pays you back with interest.',
          taps: 330,
          remember: studentCheckMemory,
          forget: {studentTimeMemory},
        ),
        EventOutcome(
          'It fails, and he learns a lot.',
          happiness: 6,
          remember: studentCheckMemory,
          forget: {studentTimeMemory},
        ),
      ]),
      EventChoice('No time', [EventOutcome('You feel old.', happiness: -4)]),
    ],
  ),
  // Later in life.
  LifeEventSpec(
    id: 'grey_hair',
    title: 'The first gray hair',
    text: 'There it is, right in the middle, waving at you.',
    minAge: 40,
    once: true,
    choices: [
      EventChoice('Wear it with pride', [
        EventOutcome('People start asking for your advice.', happiness: 6),
      ]),
      EventChoice('Dye it', costTaps: 20, [
        EventOutcome('You look like your own passport photo.', happiness: 3),
        EventOutcome('It comes out slightly purple.', happiness: -3),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'class_talk',
    mood: EventMood.good,
    title: 'Back to your old school',
    text: 'Your old teacher asks you to tell the class how you did it.',
    minRole: 3,
    minAge: 30,
    once: true,
    choices: [
      EventChoice('Tell them everything', [
        EventOutcome(
          'Thirty hands go up at once. It takes all afternoon.',
          happiness: 8,
          energy: -30,
        ),
        EventOutcome(
          'You talk for two hours. One boy asks if you know anyone famous.',
          happiness: 4,
          energy: -30,
        ),
      ]),
      EventChoice('Buy the school new computers', costTaps: 120, [
        EventOutcome(
          'They put a small sign with your name on the door.',
          happiness: 14,
        ),
      ]),
      EventChoice('Say you are too busy', [
        EventOutcome('You think about it all evening.', happiness: -3),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'parents_anniversary',
    mood: EventMood.good,
    title: "Your parents' anniversary",
    text: 'They paid your first bills. Now it is your turn to surprise them.',
    minAge: 38,
    once: true,
    // By then she is not well enough.
    notAfter: 'mother',
    choices: [
      EventChoice('Send them on a cruise', costTaps: 150, [
        EventOutcome(
          'You get forty photos of the buffet. They have never been happier.',
          happiness: 16,
        ),
      ]),
      EventChoice('Cook them dinner', [
        EventOutcome('Your mother asks for the recipe.', happiness: 8),
        EventOutcome('You order pizza in the end. They love it.', happiness: 6),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'new_hobby',
    mood: EventMood.good,
    title: 'A free Saturday',
    text: 'For the first time in years, there is nothing on the calendar.',
    minRole: 4,
    minAge: 35,
    choices: [
      EventChoice('Try pottery', costTaps: 25, [
        EventOutcome('Your bowl leaks. You keep it anyway.', happiness: 7),
        EventOutcome('Someone wants to buy it!', happiness: 6, taps: 40),
      ]),
      EventChoice('Sleep until noon', [
        EventOutcome('Best plan you had all year.', energy: 60, happiness: 3),
      ]),
      EventChoice('Work anyway', [
        EventOutcome('The office is quiet and you get a lot done.', taps: 80),
        EventOutcome('You spend it answering one email.', happiness: -5),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'old_rival',
    title: 'A call from an old rival',
    text: 'He beat you to every deal for years. Now he needs a favor.',
    minRole: 5,
    choices: [
      EventChoice('Help him out', costTaps: 100, [
        EventOutcome('He pays you back with a big client.', taps: 320),
        EventOutcome('He says thank you, and means it.', happiness: 9),
      ]),
      EventChoice('Let it ring', [
        EventOutcome('It feels great for about an hour.', happiness: 2),
        EventOutcome('He calls your competitor instead.', taps: -60),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'documentary',
    title: 'A film about you',
    text: 'A crew wants to follow you around for a month.',
    minRole: 5,
    minAge: 40,
    once: true,
    choices: [
      EventChoice('Let them film', [
        EventOutcome(
          'It wins a prize, and everyone wants to work with you.',
          happiness: 8,
          effect: _more,
          effectPercent: 20,
          effectDays: 60,
        ),
        EventOutcome('They cut it so you only ever eat lunch.', happiness: -6),
      ]),
      EventChoice('Say no, politely', [
        EventOutcome(
          'They film your rival. He is terrible at it.',
          happiness: 5,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'auction',
    title: 'Lot 42',
    text: 'The painting is ugly, but the room is bidding like crazy.',
    minRole: 6,
    choices: [
      EventChoice('Bid', costTaps: 400, [
        EventOutcome('It turns out to be a lost masterpiece!', taps: 1100),
        EventOutcome(
          'It is a very good copy. It hangs in the bathroom.',
          weight: 2,
          happiness: 3,
        ),
      ]),
      EventChoice('Keep your hand down', [
        EventOutcome('You scratch your nose. Nobody notices.', happiness: 1),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'statue',
    mood: EventMood.good,
    title: 'A statue of you',
    text: 'Your hometown wants to put you in the main square, in bronze.',
    minRole: 6,
    minAge: 48,
    once: true,
    choices: [
      EventChoice('Agree', [
        EventOutcome('The pigeons approve too.', happiness: 9),
        EventOutcome('It looks nothing like you. You love it.', happiness: 7),
      ]),
      EventChoice('Ask for a playground instead', costTaps: 200, [
        EventOutcome(
          'You hear the laughter from two streets away.',
          happiness: 18,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'letter',
    title: 'A letter from yourself',
    text: 'You wrote it at 18 and hid it in a book. "Did we make it?"',
    minAge: 55,
    once: true,
    choices: [
      EventChoice('Write back', [
        EventOutcome(
          '"Better than that. Buy comfortable shoes."',
          happiness: 12,
        ),
      ]),
      EventChoice('Put it back in the book', [
        EventOutcome('Some answers can wait.', happiness: 5),
      ]),
    ],
  ),
];
