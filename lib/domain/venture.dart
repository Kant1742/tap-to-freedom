import '../l10n/tr.dart';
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
    cost: Money.dollars(3000000),
    unlockRoleIndex: 6,
    tapsPer100Days: 120,
  ),
  VentureSpec(
    id: 'vending',
    group: VentureGroup.business,
    name: 'Vending machines',
    description: 'They never call in sick.',
    cost: Money.dollars(8000),
    unlockRoleIndex: 2,
    incomePerDay: Money.dollars(4),
  ),
  VentureSpec(
    id: 'food_truck',
    group: VentureGroup.business,
    name: 'Food truck',
    description: 'The line is the best advertising.',
    cost: Money.dollars(18000),
    unlockRoleIndex: 3,
    incomePerDay: Money.dollars(8),
  ),
  VentureSpec(
    id: 'rental',
    group: VentureGroup.business,
    name: 'Rental apartment',
    description: 'A small apartment with a tenant who pays on time.',
    cost: Money.dollars(32000),
    unlockRoleIndex: 3,
    incomePerDay: Money.dollars(16),
  ),
  VentureSpec(
    id: 'car_wash',
    group: VentureGroup.business,
    name: 'Car wash',
    description: 'People pay you to use your water.',
    cost: Money.dollars(42000),
    unlockRoleIndex: 3,
    incomePerDay: Money.dollars(20),
  ),
  VentureSpec(
    id: 'course_site',
    group: VentureGroup.business,
    name: 'Online course site',
    description: 'You recorded it once. It sells while you sleep.',
    cost: Money.dollars(52000),
    unlockRoleIndex: 3,
    incomePerDay: Money.dollars(24),
  ),
  VentureSpec(
    id: 'laundromat',
    group: VentureGroup.business,
    name: 'Laundromat',
    description: 'You keep every sock left behind.',
    cost: Money.dollars(75000),
    unlockRoleIndex: 3,
    incomePerDay: Money.dollars(34),
  ),
  VentureSpec(
    id: 'coffee_shop',
    group: VentureGroup.business,
    name: 'Coffee shop',
    description: 'You finally get coffee at cost.',
    cost: Money.dollars(110000),
    unlockRoleIndex: 4,
    incomePerDay: Money.dollars(47),
  ),
  VentureSpec(
    id: 'company',
    group: VentureGroup.business,
    name: 'Your own company',
    description: 'Your name on the door, your coffee in the kitchen.',
    cost: Money.dollars(140000),
    unlockRoleIndex: 4,
    incomePerDay: Money.dollars(54),
  ),
  VentureSpec(
    id: 'gym',
    group: VentureGroup.business,
    name: 'Neighborhood gym',
    description: 'Most members come once, in January.',
    cost: Money.dollars(180000),
    unlockRoleIndex: 4,
    incomePerDay: Money.dollars(69),
  ),
  VentureSpec(
    id: 'product',
    group: VentureGroup.business,
    name: 'A second product',
    description: 'The first one was not a fluke.',
    cost: Money.dollars(210000),
    unlockRoleIndex: 4,
    requires: 'company',
    incomePerDay: Money.dollars(78),
  ),
  VentureSpec(
    id: 'storage',
    group: VentureGroup.business,
    name: 'Self-storage',
    description: 'Rent from things people forgot they own.',
    cost: Money.dollars(270000),
    unlockRoleIndex: 4,
    incomePerDay: Money.dollars(99),
  ),
  VentureSpec(
    id: 'city',
    group: VentureGroup.business,
    name: 'Office in a new city',
    description: 'Same company, new skyline.',
    cost: Money.dollars(330000),
    unlockRoleIndex: 4,
    requires: 'product',
    incomePerDay: Money.dollars(120),
  ),
  VentureSpec(
    id: 'building',
    group: VentureGroup.business,
    name: 'Apartment building',
    description: 'Forty tenants, one leaky pipe.',
    cost: Money.dollars(600000),
    unlockRoleIndex: 5,
    requires: 'rental',
    incomePerDay: Money.dollars(260),
  ),
  VentureSpec(
    id: 'franchise',
    group: VentureGroup.business,
    name: 'Franchise',
    description: 'Other people open your offices and pay you for it.',
    cost: Money.dollars(910000),
    unlockRoleIndex: 5,
    requires: 'city',
    incomePerDay: Money.dollars(360),
  ),
  VentureSpec(
    id: 'factory',
    group: VentureGroup.business,
    name: 'Factory',
    description: 'It hums all night, and so does your account.',
    cost: Money.dollars(1300000),
    unlockRoleIndex: 5,
    incomePerDay: Money.dollars(500),
  ),
  VentureSpec(
    id: 'hotel',
    group: VentureGroup.business,
    name: 'Boutique hotel',
    description: 'The tiny soaps are included.',
    cost: Money.dollars(1600000),
    unlockRoleIndex: 5,
    incomePerDay: Money.dollars(590),
  ),
  VentureSpec(
    id: 'fund',
    group: VentureGroup.business,
    name: 'Investment fund',
    description: 'People pay you to say "it depends".',
    cost: Money.dollars(1900000),
    unlockRoleIndex: 5,
    incomePerDay: Money.dollars(670),
  ),
  VentureSpec(
    id: 'studio',
    group: VentureGroup.business,
    name: 'Movie studio',
    description: 'Explosions pay better than dialogue.',
    cost: Money.dollars(2500000),
    unlockRoleIndex: 5,
    incomePerDay: Money.dollars(800),
  ),
  VentureSpec(
    id: 'vineyard',
    group: VentureGroup.business,
    name: 'Vineyard',
    description: 'Slow money with a very good view.',
    cost: Money.dollars(2800000),
    unlockRoleIndex: 5,
    incomePerDay: Money.dollars(840),
  ),
  VentureSpec(
    id: 'mall',
    group: VentureGroup.business,
    name: 'Shopping mall',
    description: 'Everyone gets lost and buys something.',
    cost: Money.dollars(3100000),
    unlockRoleIndex: 5,
    incomePerDay: Money.dollars(890),
  ),
  VentureSpec(
    id: 'global',
    group: VentureGroup.business,
    name: 'Offices worldwide',
    description: 'Somewhere it is always Monday morning.',
    cost: Money.dollars(3500000),
    unlockRoleIndex: 6,
    requires: 'franchise',
    incomePerDay: Money.dollars(1000),
  ),
  VentureSpec(
    id: 'airline',
    group: VentureGroup.business,
    name: 'Airline',
    description: 'You always get the window seat.',
    cost: Money.dollars(4000000),
    unlockRoleIndex: 6,
    incomePerDay: Money.dollars(1100),
  ),
  VentureSpec(
    id: 'rival',
    group: VentureGroup.business,
    name: 'Buy your biggest rival',
    description: 'They were very polite about it.',
    cost: Money.dollars(4500000),
    unlockRoleIndex: 6,
    requires: 'global',
    incomePerDay: Money.dollars(1200),
  ),
  VentureSpec(
    id: 'network',
    group: VentureGroup.business,
    name: 'TV network',
    description: 'Your show gets renewed every year.',
    cost: Money.dollars(5300000),
    unlockRoleIndex: 6,
    incomePerDay: Money.dollars(1400),
  ),
  VentureSpec(
    id: 'tower',
    group: VentureGroup.business,
    name: 'A tower with your name',
    description: 'Fifty floors of rent.',
    cost: Money.dollars(6000000),
    unlockRoleIndex: 6,
    incomePerDay: Money.dollars(1600),
  ),
  VentureSpec(
    id: 'car_brand',
    group: VentureGroup.business,
    name: 'Electric car brand',
    description: 'Quiet cars, loud profits.',
    cost: Money.dollars(6900000),
    unlockRoleIndex: 6,
    incomePerDay: Money.dollars(1700),
  ),
  VentureSpec(
    id: 'bank',
    group: VentureGroup.business,
    name: 'Your own bank',
    description: 'Now you are the one offering 0.5%.',
    cost: Money.dollars(7900000),
    unlockRoleIndex: 6,
    incomePerDay: Money.dollars(1800),
  ),
  VentureSpec(
    id: 'chips',
    group: VentureGroup.business,
    name: 'Chip factory',
    description: 'Tiny products, enormous invoices.',
    cost: Money.dollars(9200000),
    unlockRoleIndex: 6,
    incomePerDay: Money.dollars(2000),
  ),
  VentureSpec(
    id: 'space',
    group: VentureGroup.business,
    name: 'Space company',
    description: 'Your satellites pass overhead every 90 minutes.',
    cost: Money.dollars(11000000),
    unlockRoleIndex: 6,
    incomePerDay: Money.dollars(2400),
  ),
  VentureSpec(
    id: 'moon',
    group: VentureGroup.business,
    name: 'Hotel on the moon',
    description: 'Great view of Earth. Breakfast floats.',
    cost: Money.dollars(13000000),
    unlockRoleIndex: 6,
    requires: 'space',
    incomePerDay: Money.dollars(2700),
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
    unlockRoleIndex: 5,
    happinessPerDay: _big,
  ),
  VentureSpec(
    id: 'club',
    group: VentureGroup.dream,
    name: 'Soccer club',
    description: 'You always knew better than the coach.',
    cost: Money.dollars(4000000),
    unlockRoleIndex: 6,
    happinessPerDay: _small,
  ),
  VentureSpec(
    id: 'museum',
    group: VentureGroup.dream,
    name: 'Museum wing',
    description: 'Your name in brass, spelled right.',
    cost: Money.dollars(5300000),
    unlockRoleIndex: 6,
    happinessPerDay: _small,
  ),
  VentureSpec(
    id: 'island',
    group: VentureGroup.dream,
    name: 'Private island',
    description: 'Population: you and one stubborn goat.',
    cost: Money.dollars(6900000),
    unlockRoleIndex: 6,
    happinessPerDay: _big,
  ),
  VentureSpec(
    id: 'orbit',
    group: VentureGroup.dream,
    name: 'A trip to orbit',
    description: 'All your problems fit behind your thumb.',
    cost: Money.dollars(9100000),
    unlockRoleIndex: 6,
    happinessPerDay: _big,
  ),
];

/// A project's size: how many taps it takes, how many days there are for
/// it, and what it pays on top, in percent of what the taps earn.
enum ProjectSize {
  small('Small', 60, 45, 35),
  medium('Medium', 200, 135, 50),
  large('Large', 600, 380, 70);

  const ProjectSize(this.label, this.taps, this.days, this.bonusPercent);
  final String label;
  final int taps;
  final int days;
  final int bonusPercent;
}

/// The role projects open at (Junior).
const int projectsRoleIndex = 1;

/// Project names by role from Junior up, then by size: small, medium, large.
/// All fifteen come by before one repeats.
const List<List<List<String>>> projectNames = [
  [
    [
      'Fix the office printer',
      'Label the server cables',
      'Test the login page',
      'Sort the shared drive',
      'Update the staff list',
      'Order new monitors',
      'Write a how-to guide',
      'Set up a new laptop',
      'Clean the mailing list',
      'Take meeting notes',
      'Check the backup',
      'Translate a flyer',
      'Fix a broken link',
      'Restock the kitchen',
      'Rename 400 files',
    ],
    [
      'Clean up the database',
      'Move files to the cloud',
      'Build a sales report',
      'Automate the invoices',
      'Tidy up the warehouse',
      'Run a customer survey',
      'Redo the spreadsheet',
      'Onboard three interns',
      'Find the missing orders',
      'Set up the help desk',
      'Film a product video',
      'Write the newsletter',
      'Plan the holiday party',
      'Map the delivery routes',
      'Compare ten suppliers',
    ],
    [
      'Rebuild the website',
      'Digitize the archive',
      'Set up the online store',
      'Replace the phone system',
      'Move the whole office',
      'Build a booking app',
      'Count the entire stock',
      'Start the company blog',
      'Test every product',
      'Redesign the catalog',
      'Create a loyalty card',
      'Wire up the new floor',
      'Write the user manual',
      'Survey 1,000 customers',
      'Launch the staff portal',
    ],
  ],
  [
    [
      'Prepare a client demo',
      'Fix a bug before lunch',
      'Train the new hire',
      'Polish the pitch deck',
      'Review a contract',
      'Pass a tricky audit',
      'Shoot the team photos',
      'Write a press release',
      'Tune the search page',
      'Test a new price',
      'Recover a lost password',
      'Host a webinar',
      'Plan the sprint',
      'Repair the dashboard',
      'Interview two people',
    ],
    [
      'Launch a new feature',
      'Run the spring sale',
      'Speed up the checkout',
      'Redesign the app icon',
      'Write the yearly report',
      'Open a pop-up store',
      'Build a chatbot',
      'Cut the cloud bill',
      'Plan a trade show',
      'Sign ten resellers',
      'Fix the refund process',
      'Launch a podcast',
      'Test the new packaging',
      'Win back old customers',
      'Set up night shifts',
    ],
    [
      'Open a new branch',
      'Launch the mobile app',
      'Pass the security audit',
      'Rebrand the company',
      'Build a training center',
      'Replace the old system',
      'Launch in five cities',
      'Create a second website',
      'Automate the warehouse',
      'Design a new product',
      'Set up a call center',
      'Start a delivery service',
      'Build the partner portal',
      'Run a national campaign',
      'Go fully paperless',
    ],
  ],
  [
    [
      'Rescue a late project',
      'Coach a nervous team',
      'Save a failing demo',
      'Settle a team argument',
      'Rewrite the offer',
      'Approve the budget',
      'Stop a data leak',
      'Brief the lawyers',
      'Calm down the investors',
      'Fix the launch plan',
      'Pick the new software',
      'Handle a bad review',
      'Sort out the overtime',
      'Judge the hackathon',
      'Unblock the designers',
    ],
    [
      'Win a big client',
      'Hire a whole team',
      'Renegotiate the lease',
      'Launch a premium plan',
      'Cut costs by a tenth',
      'Pass a surprise audit',
      'Lead the product launch',
      'Build a sales playbook',
      'Turn around a branch',
      'Sign a celebrity',
      'Set up a design lab',
      'Fix the supply chain',
      'Run the big conference',
      'Write the crisis plan',
      'Bring back a lost client',
    ],
    [
      'Move everyone to one system',
      'Open an office abroad',
      'Build a research lab',
      'Restructure the company',
      'Launch a second brand',
      'Win a government contract',
      'Double the sales team',
      'Create a new department',
      "Take over a competitor's client",
      'Build a data center',
      'Launch in ten countries',
      'Set new company standards',
      'Rebuild the product line',
      'Start a training academy',
      'Plan the new headquarters',
    ],
  ],
  [
    [
      'Calm an angry client',
      'Charm the board',
      'Defend the budget',
      'Save the big account',
      'Close a side deal',
      'Fix a leaked memo',
      'Give a keynote',
      'Settle a lawsuit',
      'Interview a director',
      'Bless the new logo',
      'Golf with a client',
      'Rescue a merger call',
      'Sign off the audit',
      'Answer a journalist',
      'Mentor a rising star',
    ],
    [
      'Merge two departments',
      'Win a five-year contract',
      'Buy a small startup',
      'Launch a consulting arm',
      'Sell an old division',
      'Raise the prices',
      'Poach a star team',
      'Rewrite the strategy',
      'Open a private lounge',
      'Lead a joint venture',
      'Fix a broken partnership',
      'Sponsor a marathon',
      'Renew every big contract',
      'Build an advisory board',
      'Pitch to a car maker',
    ],
    [
      'Enter a new market',
      'Merge with a rival',
      'Build a new campus',
      'Launch a global brand',
      'Take the firm public',
      'Save a failing company',
      'Win the airport contract',
      'Rebuild a city district',
      'Create an industry standard',
      'Launch a research institute',
      'Digitize a hospital',
      'Modernize the railway',
      'Open twenty branches',
      'Set up a pension fund',
      'Plan the next ten years',
    ],
  ],
  [
    [
      'Close a funding round',
      'Pick the next unicorn',
      'Fire a bad CEO',
      'Read 200 pitches',
      "Save a startup's payroll",
      'Host an investor dinner',
      'Name a new chairman',
      'Block a hostile bid',
      'Sell shares quietly',
      'Judge a pitch contest',
      'Fly in for a handshake',
      'Rewrite the term sheet',
      'Reassure a pension fund',
      'Find a missing founder',
      'Vote on a merger',
    ],
    [
      'Turn a company around',
      'Raise a second fund',
      'Merge three startups',
      'Take a brand private',
      'Sell a robot maker',
      'Launch a biotech firm',
      'Rescue a grocery chain',
      'Buy a shipping line',
      'Fund a solar farm',
      'Replace an entire board',
      'Split up a giant',
      'Revive a toy company',
      'Buy a chain of clinics',
      'List a company abroad',
      'Launch a green fund',
    ],
    [
      'Build a new industry',
      'Raise a billion-dollar fund',
      'Merge two airlines',
      'Rescue a national bank',
      'Build a wind farm at sea',
      'Rebuild a car company',
      'Fund a cure',
      'Connect a country to 6G',
      'Buy a movie empire',
      'Launch a private railway',
      'Build a battery factory',
      'Save a steel town',
      'Create a tech hub',
      'Finance a new port',
      'Bring a factory back home',
    ],
  ],
  [
    [
      'Speak at the summit',
      'Ring the opening bell',
      'Lunch with a president',
      'Sign a book deal',
      'Pose for a magazine',
      'Advise a prime minister',
      'Settle a trade dispute',
      'Open a museum',
      'Testify in Congress',
      'Name a stadium',
      'Write a famous memo',
      'Meet a princess',
      'Launch a scholarship',
      'End a price war',
      'Judge a TV show',
    ],
    [
      'Take the company public',
      'Buy a rival overnight',
      'Build a rocket pad',
      'Merge two giants',
      'Launch a world tour',
      'Rescue a currency',
      'Buy a famous brand',
      'Host the world games',
      'Build a floating office',
      'Sell half the empire',
      'Start a space program',
      'Clean up a river',
      'Fund a hundred schools',
      'Win a patent war',
      'Launch a satellite',
    ],
    [
      'Design a new city',
      'Build a bridge between countries',
      'Electrify a continent',
      'Mine an asteroid',
      'Bring water to a desert',
      'Build the tallest tower',
      'Dig a tunnel under the sea',
      'Launch a space station',
      'Replant a rainforest',
      'Put a robot on Mars',
      'Rebuild the power grid',
      'Build a flying taxi network',
      'Clean up the ocean',
      'Connect the last village',
      'Found a university',
    ],
  ],
];

/// The name of the project on offer after [done] finished ones, in the
/// language of the game.
String projectName(int roleIndex, ProjectSize size, int done) {
  final names =
      projectNames[(roleIndex - projectsRoleIndex).clamp(
        0,
        projectNames.length - 1,
      )][size.index];
  return tr(names[done % names.length]);
}

/// What a weekend gig can be. Each new offer is the next one.
const List<String> gigNames = [
  'Deliver pizzas',
  'Walk five dogs',
  'Help a neighbor',
  'Paint a fence',
  'Drive a taxi',
  'Film a wedding',
  'Tutor a student',
  'Fix a bicycle',
  'Mow lawns',
  'Sell lemonade',
  'Build a wardrobe',
  'Wash cars',
  'Babysit twins',
  'Check coats',
  'Repair a laptop',
  'Hand out flyers',
  'Judge a chili cook-off',
  'Shovel snow',
  'Play at a cafe',
  'Wait tables',
  'Clear a garage',
  'Water the plants',
  'Guide a tour',
  'Be a mascot',
  'Sell old vinyl',
  'Pick apples',
  'Design a logo',
  'Host a pub quiz',
  'Pet-sit a grumpy cat',
  'Bake 200 cookies',
];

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

  /// Its name, with [done] projects finished before it.
  String nameAfter(int done) => projectName(roleIndex, size, done);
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
