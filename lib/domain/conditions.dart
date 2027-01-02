import 'booster.dart';
import 'life_event.dart';
import 'place.dart';
import 'venture.dart';

/// Hard times a scenario puts the player through, on top of the usual
/// rules. They hold for as long as the life has [flag]; the values here
/// that nobody changes mean "as usual".
final class Conditions {
  const Conditions({
    this.flag = '',
    this.label = '',
    this.notes = const [],
    this.tapPercent = 100,
    this.workPercent = 100,
    this.gigPercent = 100,
    this.healthSpeedPercent = 100,
    this.healthCarePercent = 100,
    this.maxEnergy = 100,
    this.happinessBase = 50,
    this.maxHappiness = 100,
    this.eventPausePercent = 100,
    this.extraInflationBp = 0,
    this.deploymentBp = 0,
    this.endsAfterDays,
    this.blockedInvestments = const {},
    this.blockedLife = const {},
    this.blockedBoosters = const {},
    this.blockedVentures = const {},
    this.blockedProjects = const {},
    this.blockedEvents = const {},
    this.blockedPlaces = const {},
  });

  /// The fact that makes them hold, stored with the life's other flags.
  final String flag;

  /// One or two words shown on whatever they block, such as "War".
  final String label;

  /// What is different, one line each, for the player.
  final List<String> notes;

  /// Money per tap, what the team and businesses earn, gig pay, how fast
  /// health falls and what health care costs, in percent of the usual.
  final int tapPercent;
  final int workPercent;
  final int gigPercent;
  final int healthSpeedPercent;
  final int healthCarePercent;

  /// The most energy the player can have, in points.
  final int maxEnergy;

  /// Where happiness drifts to by itself and the most it can be, in points.
  final int happinessBase;
  final int maxHappiness;

  /// The pause between life events, in percent of the usual: more happens in
  /// hard times.
  final int eventPausePercent;

  /// Inflation on top of the real year's, in basis points a year. Pay
  /// catches up only once a year.
  final int extraInflationBp;

  /// The yearly chance of being sent to the front, in basis points.
  final int deploymentBp;

  /// When they end by themselves, in days; null for never.
  final int? endsAfterDays;

  /// What cannot be used, by id. Blocked investments can be neither bought
  /// nor sold.
  final Set<String> blockedInvestments;
  final Set<String> blockedLife;
  final Set<String> blockedBoosters;
  final Set<String> blockedVentures;
  final Set<ProjectSize> blockedProjects;
  final Set<String> blockedEvents;
  final Set<String> blockedPlaces;
}

/// Lasting facts of the hard scenarios.
const String atWarFlag = 'at_war';
const String invadedFlag = 'invaded';
const String joblessFlag = 'jobless';
const String pandemicFlag = 'pandemic';
const String hyperinflationFlag = 'hyperinflation';
const String replacedFlag = 'replaced_by_ai';
const String weakHeartFlag = 'weak_heart';

/// Everything that takes going out, for whoever has to stay at home. The gym
/// is fine with a home gym.
const Set<String> _outdoorBoosters = {
  'run',
  'gym',
  'friends',
  'spa',
  'checkup',
};
const Set<String> _trips = {'camping', 'week_away', 'abroad', 'world_tour'};
const Set<String> _outdoorDreams = {'bike', 'car', 'cabin', 'boat'};
const Set<String> _outdoorEvents = {
  'wallet',
  'party',
  'marathon',
  'reunion',
  'volunteer',
  'meet',
  'meet_dog',
  'meet_train',
  'meet_dance',
  'overtime',
  'friend_loan',
  'wedding',
  'parents_anniversary',
  'class_talk',
  'new_hobby',
  'documentary',
  'auction',
  'statue',
  'quiet_sunday',
  'billboard',
  'old_puppy',
  'school_play',
  'dog_bite',
  'hospital_call',
  'move_away',
  'boarding_school',
  'police_call',
  'slammed_door',
};

const Set<String> _allPlaces = {cityPlaceId, abroadPlaceId, familyPlaceId};

/// Your country attacked another one.
const Conditions warConditions = Conditions(
  flag: atWarFlag,
  label: 'War',
  eventPausePercent: 50,
  notes: [
    'Stocks, options and ETFs are blocked. Nobody knows for how long.',
    'Happiness never gets above 50.',
    'Foreign companies left: no large projects, gigs pay half, and some '
        'businesses are gone.',
    'Strangers online hate you for your passport.',
    'Every 365 days there is a 5% chance you are sent to the front. Half of '
        'those sent do not come back.',
  ],
  gigPercent: 50,
  happinessBase: 40,
  maxHappiness: 50,
  deploymentBp: 500,
  blockedInvestments: {'etf', 'stocks', 'dividend_stocks', 'options'},
  blockedLife: {'abroad', 'world_tour'},
  blockedVentures: {'franchise', 'fund', 'global'},
  blockedProjects: {ProjectSize.large},
  blockedEvents: {'viral', 'headhunter'},
  blockedPlaces: {abroadPlaceId},
);

/// Your country was attacked by its neighbor.
const Conditions invadedConditions = Conditions(
  flag: invadedFlag,
  label: 'Under attack',
  eventPausePercent: 50,
  notes: [
    'Electricity works 15 hours a day, so your team and businesses earn '
        'a third less.',
    'You cannot leave the house, or you will be mobilized: no trips, runs '
        'or friends.',
    'Happiness never gets above 50.',
    'You earn 25% less per tap.',
  ],
  tapPercent: 75,
  // 15 of 24 hours.
  workPercent: 63,
  happinessBase: 40,
  maxHappiness: 50,
  blockedLife: _trips,
  blockedBoosters: _outdoorBoosters,
  blockedVentures: _outdoorDreams,
  blockedEvents: _outdoorEvents,
  blockedPlaces: _allPlaces,
);

/// Fired, until an offer is accepted.
const Conditions joblessConditions = Conditions(
  flag: joblessFlag,
  label: 'No job',
  eventPausePercent: 35,
  notes: [
    'Without a job you earn 60% less per tap.',
    'Job offers come now and then. Take one, or hold out for more.',
    'Nobody helps you with the bills.',
  ],
  tapPercent: 40,
  happinessBase: 40,
  blockedProjects: {ProjectSize.medium, ProjectSize.large},
  // Whoever has no job does not work too much, and has no clients.
  blockedEvents: {
    'overtime',
    'headhunter',
    'burnout',
    'argument',
    'move_away',
    'hospital_call',
    'dog_bite',
    'boarding_school',
    'slammed_door',
  },
);

/// Two years at home.
const Conditions pandemicConditions = Conditions(
  flag: pandemicFlag,
  label: 'Lockdown',
  eventPausePercent: 50,
  notes: [
    'For 730 days you cannot go out: no trips, runs or friends.',
    'You earn 20% less per tap.',
    'Everyone orders in, so gigs pay double.',
  ],
  tapPercent: 80,
  gigPercent: 200,
  happinessBase: 40,
  endsAfterDays: 730,
  blockedLife: _trips,
  blockedBoosters: _outdoorBoosters,
  blockedVentures: _outdoorDreams,
  blockedEvents: _outdoorEvents,
  blockedPlaces: _allPlaces,
);

/// Money that melts.
const Conditions hyperinflationConditions = Conditions(
  flag: hyperinflationFlag,
  label: 'Inflation',
  eventPausePercent: 50,
  notes: [
    'Prices rise every day, adding 40% a year on top of normal '
        'inflation.',
    'Your pay catches up only once a year.',
    'Cash and bank savings lose value fast. Things that earn money keep '
        'theirs.',
  ],
  extraInflationBp: 4000,
  happinessBase: 45,
);

/// A program does your job.
const Conditions replacedConditions = Conditions(
  flag: replacedFlag,
  label: 'AI',
  eventPausePercent: 50,
  notes: [
    'Work by hand is worth half: 50% less per tap.',
    'Machines are cheap: your team and businesses earn 50% more.',
  ],
  tapPercent: 50,
  workPercent: 150,
  blockedEvents: {'overtime', 'headhunter'},
);

/// A body that needs care.
const Conditions weakHeartConditions = Conditions(
  flag: weakHeartFlag,
  label: 'Doctor says no',
  eventPausePercent: 50,
  notes: [
    'Your health falls 10 times faster. Food and health care decide how '
        'long you live.',
    'You have at most 70 energy.',
    'No energy drinks, no runs, no overtime.',
  ],
  healthSpeedPercent: 1000,
  maxEnergy: 70,
  blockedBoosters: {'energy_drink', 'run'},
  blockedEvents: {'marathon', 'overtime'},
);

/// What only happens in the hard scenarios.
const List<LifeEventSpec> hardTimesEvents = [
  // War: your side started it.
  LifeEventSpec(
    id: deployedEventId,
    mood: EventMood.bad,
    title: 'The letter',
    text:
        'Be at the station at 7 tomorrow. If you hide, they will find you. '
        'Half of the men on that train will never come home.',
    onlyCalled: true,
    choices: [
      EventChoice('You have no choice', [
        EventOutcome(
          'You come home months later. You do not talk about it.',
          happiness: -25,
          health: -15,
          effect: TimedEffectKind.tapLess,
          effectPercent: 25,
          effectDays: 60,
        ),
        EventOutcome(
          'The letter to your parents is very short.',
          addFlag: fallenFlag,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'war_comments',
    mood: EventMood.bad,
    title: 'Four hundred comments',
    text: 'You posted a photo of your lunch. They write about the war.',
    needs: [atWarFlag],
    choices: [
      EventChoice('Read all of them', [
        EventOutcome(
          'Some of them are right. That is the worst part.',
          happiness: -8,
        ),
        EventOutcome(
          'One stranger writes: "Take care of yourself."',
          happiness: 4,
        ),
      ]),
      EventChoice('Delete the app', [
        EventOutcome('Quiet at last. Also lonely.', happiness: -3),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'war_client',
    mood: EventMood.bad,
    title: 'A client abroad hesitates',
    text: '"It is not about you," she says. "But the payment system..."',
    needs: [atWarFlag],
    choices: [
      EventChoice('Find a way around, for a fee', costTaps: 40, [
        EventOutcome('It takes three banks and a cousin.', taps: 130),
        EventOutcome('The transfer is lost between two banks.', happiness: -4),
      ]),
      EventChoice('Let the client go', [
        EventOutcome('She sends you a kind letter.', happiness: -3),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'war_friend',
    mood: EventMood.bad,
    title: 'A friend is leaving',
    text: 'One suitcase, a one-way ticket. "Come with me when you can."',
    needs: [atWarFlag],
    choices: [
      EventChoice('Help with the ticket', costTaps: 60, [
        EventOutcome('A photo arrives: a small room, a big sky.', happiness: 9),
      ]),
      EventChoice('Say goodbye at the station', [
        EventOutcome('You wave long after the train is gone.', happiness: -4),
      ]),
    ],
  ),
  // War 2: they came to you.
  LifeEventSpec(
    id: 'power_cut',
    mood: EventMood.bad,
    title: 'Dark again',
    text: 'The lights go out at six. A shop still has one generator.',
    needs: [invadedFlag],
    without: [generatorFlag],
    urgent: true,
    repeatGap: 4,
    choices: [
      EventChoice('Buy the generator', costTaps: 400, [
        EventOutcome(
          'It roars like a tractor. Your team and businesses run all day.',
          happiness: 6,
          addFlag: generatorFlag,
        ),
      ]),
      EventChoice('Light a candle', [
        EventOutcome('You work until the wax runs out.', energy: -20),
        EventOutcome('The neighbors bring soup and a guitar.', happiness: 6),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'siren',
    mood: EventMood.bad,
    title: 'The siren',
    text: 'Third time tonight. The cellar is cold.',
    needs: [invadedFlag],
    choices: [
      EventChoice('Go down to the cellar', [
        EventOutcome('Everyone is there, even the cat.', energy: -50),
      ]),
      EventChoice('Stay in bed', [
        EventOutcome('Nothing happens. This time.', happiness: -3),
        EventOutcome(
          'The windows are gone. You are lucky.',
          health: -10,
          happiness: -6,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'aid_parcel',
    mood: EventMood.good,
    title: 'A box from strangers',
    text: 'Tea, batteries, and a drawing by a child you will never meet.',
    needs: [invadedFlag],
    choices: [
      EventChoice('Keep it', [
        EventOutcome('The drawing goes on the fridge.', happiness: 9),
      ]),
      EventChoice('Pass it on to the family downstairs', [
        EventOutcome(
          'They keep the tea and give you the drawing.',
          happiness: 13,
        ),
      ]),
    ],
  ),
  // Laid off.
  LifeEventSpec(
    id: 'job_offer',
    title: 'A job offer',
    text: 'Less than you had, and a longer way to work. But it is a job.',
    needs: [joblessFlag],
    urgent: true,
    choices: [
      EventChoice('Take it', [
        EventOutcome(
          'You have a desk again. Someone even says good morning.',
          happiness: 12,
          removeFlag: joblessFlag,
        ),
      ]),
      EventChoice('Ask for more', [
        EventOutcome(
          'They say yes, with a bonus for signing.',
          taps: 250,
          happiness: 18,
          removeFlag: joblessFlag,
          weight: 2,
        ),
        EventOutcome(
          '"We went with someone else." Back to waiting.',
          happiness: -8,
          weight: 3,
        ),
      ]),
    ],
  ),
  // Pandemic.
  LifeEventSpec(
    id: 'balcony',
    mood: EventMood.good,
    title: 'Music from the balconies',
    text: 'Someone plays a trumpet. Badly, and with great courage.',
    needs: [pandemicFlag],
    choices: [
      EventChoice('Join in with a pan', [
        EventOutcome('The whole street claps for each other.', happiness: 10),
      ]),
      EventChoice('Close the window, you have a call', [
        EventOutcome('Your boss hears the trumpet anyway.', taps: 20),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'fever',
    mood: EventMood.bad,
    title: 'You cannot smell the coffee',
    text: 'The test says what you already know.',
    needs: [pandemicFlag],
    once: true,
    choices: [
      EventChoice('Stay in bed for two weeks', [
        EventOutcome(
          'Slow days, soup, old movies. You recover.',
          health: -2,
          effect: TimedEffectKind.tapLess,
          effectPercent: 30,
          effectDays: 14,
        ),
      ]),
      EventChoice('Work through it', [
        EventOutcome('You cough through every call.', health: -9, taps: 40),
      ]),
    ],
  ),
  // Hyperinflation.
  LifeEventSpec(
    id: 'price_tags',
    mood: EventMood.bad,
    title: 'The price changed while you stood in line',
    text: 'The man in front of you is paying for bread with a brick of cash.',
    needs: [hyperinflationFlag],
    choices: [
      EventChoice('Stock up on everything', costTaps: 50, [
        EventOutcome(
          'A month later it is worth double. You sell some.',
          taps: 100,
          weight: 2,
        ),
        EventOutcome(
          'The freezer breaks. You eat ice cream for three days, and then '
          'nobody wants ice cream.',
          happiness: -3,
        ),
      ]),
      EventChoice('Buy just the bread', [
        EventOutcome('It is good bread. It should be.', happiness: -2),
      ]),
    ],
  ),
  // Replaced by AI.
  LifeEventSpec(
    id: 'ai_mistake',
    mood: EventMood.bad,
    title: 'The machine made a mistake',
    text: 'It sent 9,000 customers a love letter. They need a human.',
    needs: [replacedFlag],
    choices: [
      EventChoice('Fix it, for triple pay', [
        EventOutcome('You keep the best letter.', taps: 110, energy: -40),
      ]),
      EventChoice('Enjoy the moment', [
        EventOutcome('You make popcorn.', happiness: 10),
      ]),
    ],
  ),
  // Weak heart.
  LifeEventSpec(
    id: 'heart_flutter',
    mood: EventMood.bad,
    title: 'Your heart skips',
    text: 'Only for a second. You sit down on the stairs.',
    needs: [weakHeartFlag],
    choices: [
      EventChoice('See the specialist', costTaps: 200, [
        EventOutcome('New pills, new hope.', health: 9),
      ]),
      EventChoice('Rest for a while', [
        EventOutcome(
          'You watch the clouds and feel better.',
          health: 2,
          effect: TimedEffectKind.tapLess,
          effectPercent: 20,
          effectDays: 30,
        ),
      ]),
    ],
  ),
];
