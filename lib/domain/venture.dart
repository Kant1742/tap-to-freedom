import 'life.dart';
import 'money.dart';

/// What the player buys once to build a life around the job.
enum VentureGroup {
  /// People who do part of the work.
  team('Your team', 'Hire'),

  /// Things that earn money every day, whether the player works or not.
  business('Your businesses', 'Businesses for sale'),

  /// Things that cost money and make life better.
  dream('Your dreams', 'Dreams');

  const VentureGroup(this.title, this.offer);

  /// Headings over what is owned, and over what can be bought.
  final String title;
  final String offer;
}

/// One person, business or dream, bought once.
final class VentureSpec {
  const VentureSpec({
    required this.id,
    required this.group,
    required this.name,
    required this.description,
    required this.cost,
    required this.unlockRoleIndex,
    this.requires,
    this.tapsPer100Days = 0,
    this.incomePerDay = Money.zero,
    this.happinessPerDay = 0,
  });

  /// Stable id stored in save files. Never change it once released.
  final String id;
  final VentureGroup group;
  final String name;
  final String description;
  final Money cost;
  final int unlockRoleIndex;

  /// Another venture that must be owned first.
  final String? requires;

  /// Work a team member does, in the player's own taps per 100 game days.
  final int tapsPer100Days;

  /// What a business earns a day, before inflation.
  final Money incomePerDay;

  /// Happiness a dream adds a day, in life points.
  final int happinessPerDay;
}

const int _small = lifePoint ~/ 150;
const int _big = lifePoint ~/ 80;

/// Every venture, in the order shown. A day is 4 seconds of play.
const List<VentureSpec> defaultVentures = [
  VentureSpec(
    id: 'assistant',
    group: VentureGroup.team,
    name: 'Assistant',
    description: 'Answers the mail you keep avoiding.',
    cost: Money.dollars(2900),
    unlockRoleIndex: 2,
    tapsPer100Days: 40,
  ),
  VentureSpec(
    id: 'specialist',
    group: VentureGroup.team,
    name: 'Bright graduate',
    description: 'Knows every shortcut and tells you about them.',
    cost: Money.dollars(6900),
    unlockRoleIndex: 2,
    tapsPer100Days: 40,
  ),
  VentureSpec(
    id: 'manager',
    group: VentureGroup.team,
    name: 'Project manager',
    description: 'Turns your ideas into a calendar.',
    cost: Money.dollars(30000),
    unlockRoleIndex: 3,
    tapsPer100Days: 60,
  ),
  VentureSpec(
    id: 'sales_lead',
    group: VentureGroup.team,
    name: 'Sales lead',
    description: 'Could sell you your own desk.',
    cost: Money.dollars(160000),
    unlockRoleIndex: 4,
    tapsPer100Days: 60,
  ),
  VentureSpec(
    id: 'director',
    group: VentureGroup.team,
    name: 'Operations director',
    description: 'Runs the office better than you did.',
    cost: Money.dollars(1000000),
    unlockRoleIndex: 5,
    tapsPer100Days: 80,
  ),
  VentureSpec(
    id: 'successor',
    group: VentureGroup.team,
    name: 'Your successor',
    description: 'Reminds you of yourself, only calmer.',
    cost: Money.dollars(3800000),
    unlockRoleIndex: 6,
    tapsPer100Days: 120,
  ),
  VentureSpec(
    id: 'rental',
    group: VentureGroup.business,
    name: 'Rental apartment',
    description: 'A small apartment with a tenant who pays on time.',
    cost: Money.dollars(32000),
    unlockRoleIndex: 3,
    incomePerDay: Money.dollars(26),
  ),
  VentureSpec(
    id: 'course_site',
    group: VentureGroup.business,
    name: 'Online course site',
    description: 'You recorded it once. It sells while you sleep.',
    cost: Money.dollars(52000),
    unlockRoleIndex: 3,
    incomePerDay: Money.dollars(40),
  ),
  VentureSpec(
    id: 'company',
    group: VentureGroup.business,
    name: 'Your own company',
    description: 'Your name on the door, your coffee in the kitchen.',
    cost: Money.dollars(140000),
    unlockRoleIndex: 4,
    incomePerDay: Money.dollars(90),
  ),
  VentureSpec(
    id: 'product',
    group: VentureGroup.business,
    name: 'A second product',
    description: 'The first one was not a fluke.',
    cost: Money.dollars(210000),
    unlockRoleIndex: 4,
    requires: 'company',
    incomePerDay: Money.dollars(130),
  ),
  VentureSpec(
    id: 'city',
    group: VentureGroup.business,
    name: 'Office in a new city',
    description: 'Same company, new skyline.',
    cost: Money.dollars(330000),
    unlockRoleIndex: 4,
    requires: 'product',
    incomePerDay: Money.dollars(200),
  ),
  VentureSpec(
    id: 'franchise',
    group: VentureGroup.business,
    name: 'Franchise',
    description: 'Other people open your offices and pay you for it.',
    cost: Money.dollars(910000),
    unlockRoleIndex: 5,
    requires: 'city',
    incomePerDay: Money.dollars(450),
  ),
  VentureSpec(
    id: 'factory',
    group: VentureGroup.business,
    name: 'Factory',
    description: 'It hums all night, and so does your account.',
    cost: Money.dollars(1300000),
    unlockRoleIndex: 5,
    incomePerDay: Money.dollars(620),
  ),
  VentureSpec(
    id: 'fund',
    group: VentureGroup.business,
    name: 'Investment fund',
    description: 'People pay you to say "it depends".',
    cost: Money.dollars(1900000),
    unlockRoleIndex: 5,
    incomePerDay: Money.dollars(840),
  ),
  VentureSpec(
    id: 'vineyard',
    group: VentureGroup.business,
    name: 'Vineyard',
    description: 'Slow money with a very good view.',
    cost: Money.dollars(3200000),
    unlockRoleIndex: 6,
    incomePerDay: Money.dollars(1200),
  ),
  VentureSpec(
    id: 'global',
    group: VentureGroup.business,
    name: 'Offices worldwide',
    description: 'Somewhere it is always Monday morning.',
    cost: Money.dollars(5600000),
    unlockRoleIndex: 6,
    requires: 'franchise',
    incomePerDay: Money.dollars(2000),
  ),
  VentureSpec(
    id: 'rival',
    group: VentureGroup.business,
    name: 'Buy your biggest rival',
    description: 'They were very polite about it.',
    cost: Money.dollars(11000000),
    unlockRoleIndex: 6,
    requires: 'global',
    incomePerDay: Money.dollars(3800),
  ),
  VentureSpec(
    id: 'tower',
    group: VentureGroup.business,
    name: 'A tower with your name',
    description: 'Fifty floors of rent.',
    cost: Money.dollars(22000000),
    unlockRoleIndex: 6,
    incomePerDay: Money.dollars(7200),
  ),
  VentureSpec(
    id: 'bank',
    group: VentureGroup.business,
    name: 'Your own bank',
    description: 'Now you are the one offering 0.5%.',
    cost: Money.dollars(45000000),
    unlockRoleIndex: 6,
    incomePerDay: Money.dollars(13000),
  ),
  VentureSpec(
    id: 'space',
    group: VentureGroup.business,
    name: 'Space company',
    description: 'Your satellites pass overhead every 90 minutes.',
    cost: Money.dollars(96000000),
    unlockRoleIndex: 6,
    incomePerDay: Money.dollars(26000),
  ),
  VentureSpec(
    id: 'bike',
    group: VentureGroup.dream,
    name: 'Good bicycle',
    description: 'The wind is free.',
    cost: Money.dollars(1200),
    unlockRoleIndex: 1,
    happinessPerDay: _small,
  ),
  VentureSpec(
    id: 'guitar',
    group: VentureGroup.dream,
    name: 'Guitar',
    description: 'Four chords are enough.',
    cost: Money.dollars(4000),
    unlockRoleIndex: 2,
    happinessPerDay: _small,
  ),
  VentureSpec(
    id: 'car',
    group: VentureGroup.dream,
    name: 'Your first car',
    description: 'It rattles, but it is yours.',
    cost: Money.dollars(10000),
    unlockRoleIndex: 2,
    happinessPerDay: _small,
  ),
  VentureSpec(
    id: 'garden',
    group: VentureGroup.dream,
    name: 'A garden',
    description: 'Tomatoes that taste of tomatoes.',
    cost: Money.dollars(25000),
    unlockRoleIndex: 3,
    happinessPerDay: _small,
  ),
  VentureSpec(
    id: 'cabin',
    group: VentureGroup.dream,
    name: 'Cabin in the woods',
    description: 'No signal. That is the point.',
    cost: Money.dollars(150000),
    unlockRoleIndex: 4,
    happinessPerDay: _big,
  ),
  VentureSpec(
    id: 'boat',
    group: VentureGroup.dream,
    name: 'Sailboat',
    description: 'The two best days: buying it and today.',
    cost: Money.dollars(270000),
    unlockRoleIndex: 4,
    happinessPerDay: _small,
  ),
  VentureSpec(
    id: 'villa',
    group: VentureGroup.dream,
    name: 'Villa by the sea',
    description: 'You can hear the waves from the kitchen.',
    cost: Money.dollars(1500000),
    unlockRoleIndex: 5,
    happinessPerDay: _big,
  ),
  VentureSpec(
    id: 'charity',
    group: VentureGroup.dream,
    name: 'Your own charity',
    description: 'A school, a well, a hundred thank-you letters.',
    cost: Money.dollars(2400000),
    unlockRoleIndex: 6,
    happinessPerDay: _big,
  ),
  VentureSpec(
    id: 'club',
    group: VentureGroup.dream,
    name: 'Soccer club',
    description: 'You always knew better than the coach.',
    cost: Money.dollars(8000000),
    unlockRoleIndex: 6,
    happinessPerDay: _small,
  ),
  VentureSpec(
    id: 'museum',
    group: VentureGroup.dream,
    name: 'Museum wing',
    description: 'Your name in brass, spelled right.',
    cost: Money.dollars(16000000),
    unlockRoleIndex: 6,
    happinessPerDay: _small,
  ),
  VentureSpec(
    id: 'island',
    group: VentureGroup.dream,
    name: 'Private island',
    description: 'Population: you and one stubborn goat.',
    cost: Money.dollars(32000000),
    unlockRoleIndex: 6,
    happinessPerDay: _big,
  ),
  VentureSpec(
    id: 'orbit',
    group: VentureGroup.dream,
    name: 'A trip to orbit',
    description: 'All your problems fit behind your thumb.',
    cost: Money.dollars(64000000),
    unlockRoleIndex: 6,
    happinessPerDay: _big,
  ),
];

/// A project's size: how many taps it takes, how many days there are for
/// it, and what it pays on top, in percent of what the taps earn.
enum ProjectSize {
  small('Small', 60, 45, 25),
  medium('Medium', 200, 135, 35),
  large('Large', 600, 380, 50);

  const ProjectSize(this.label, this.taps, this.days, this.bonusPercent);
  final String label;
  final int taps;
  final int days;
  final int bonusPercent;
}

/// The role projects open at (Junior).
const int projectsRoleIndex = 1;

/// Project names by role from Junior up: small, medium, large.
const List<List<String>> _projectNames = [
  ['Fix the office printer', 'Clean up the database', 'Rebuild the website'],
  ['Prepare a client demo', 'Launch a new feature', 'Open a new branch'],
  ['Rescue a late project', 'Win a big client', 'Move everyone to one system'],
  ['Calm an angry client', 'Merge two departments', 'Enter a new market'],
  ['Close a funding round', 'Turn a company around', 'Build a new industry'],
  ['Speak at the summit', 'Take the company public', 'Design a new city'],
];

String projectName(int roleIndex, ProjectSize size) =>
    _projectNames[(roleIndex - projectsRoleIndex).clamp(
      0,
      _projectNames.length - 1,
    )][size.index];

/// A project being worked on.
final class Project {
  const Project({
    required this.size,
    required this.roleIndex,
    required this.workLeft,
    required this.pay,
    required this.untilMinute,
  });

  final ProjectSize size;

  /// The role it was started at, for its name.
  final int roleIndex;

  /// Work still to do, in hundredths of a tap.
  final int workLeft;

  /// What it pays when done in time.
  final Money pay;
  final int untilMinute;

  String get name => projectName(roleIndex, size);
  double get progress => 1 - workLeft / (size.taps * 100);

  Project withWorkLeft(int work) => Project(
    size: size,
    roleIndex: roleIndex,
    workLeft: work,
    pay: pay,
    untilMinute: untilMinute,
  );

  @override
  bool operator ==(Object other) =>
      other is Project &&
      other.size == size &&
      other.roleIndex == roleIndex &&
      other.workLeft == workLeft &&
      other.pay == pay &&
      other.untilMinute == untilMinute;

  @override
  int get hashCode => Object.hash(size, roleIndex, workLeft, pay, untilMinute);
}

/// How daring a deal is: the chance it works out, and what comes back for
/// each dollar if it does or does not, in percent.
enum DealRisk {
  safe('Safe', 'A sound business that needs cash', 88, 125, 60),
  balanced('Balanced', 'A growing company with a good story', 62, 180, 25),
  bold('Bold', 'Two students and a very big idea', 30, 420, 0);

  const DealRisk(
    this.label,
    this.description,
    this.chancePercent,
    this.winPercent,
    this.losePercent,
  );
  final String label;
  final String description;
  final int chancePercent;
  final int winPercent;
  final int losePercent;
}

/// The role deals open at (General Partner).
const int dealsRoleIndex = 5;

/// Money put into someone else's company until a day it pays back, or not.
final class Deal {
  const Deal({
    required this.risk,
    required this.stake,
    required this.untilMinute,
  });

  final DealRisk risk;
  final Money stake;
  final int untilMinute;

  @override
  bool operator ==(Object other) =>
      other is Deal &&
      other.risk == risk &&
      other.stake == stake &&
      other.untilMinute == untilMinute;

  @override
  int get hashCode => Object.hash(risk, stake, untilMinute);
}
