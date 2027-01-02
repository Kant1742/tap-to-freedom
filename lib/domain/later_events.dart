import 'booster.dart';
import 'life_event.dart';

const _more = TimedEffectKind.tapMore;
const _less = TimedEffectKind.tapLess;

/// Choices that come back years later, and the big moments of the second
/// half of life. The choices are remembered in `life_event.dart`.
const List<LifeEventSpec> laterEvents = [
  // The big choices that come back.
  LifeEventSpec(
    id: 'quiet_sunday',
    mood: EventMood.bad,
    title: 'A quiet Sunday',
    text:
        '{Name} used to call on Sundays. Not anymore. Maybe it goes back to '
        'the '
        'school play you missed for a meeting.',
    childFrom: 21,
    needs: [kidsFlag],
    maxHurt: 4,
    recalls: missedPlayMemory,
    choices: [
      EventChoice('Drive there and say sorry', costTaps: 180, [
        EventOutcome(
          'You talk until midnight. Next Sunday, the phone rings.',
          happiness: 12,
          childHurt: -1,
        ),
      ]),
      EventChoice('Wait for a call', [
        EventOutcome('It is a long wait.', happiness: -12, childHurt: 3),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'tree_number_two',
    mood: EventMood.good,
    title: 'Tree Number Two',
    text: '{Name} calls. "Remember the play? I still have the costume."',
    childFrom: 21,
    needs: [kidsFlag],
    maxHurt: 4,
    recalls: sawPlayMemory,
    choices: [
      EventChoice('Laugh about it together', [
        EventOutcome(
          'You talk for two hours about a cardboard tree.',
          happiness: 15,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'food_truck',
    title: 'The food truck',
    text:
        'Years ago, you lent a friend money for a food truck. Today you '
        'wonder how he is doing.',
    recalls: loanMemory,
    yearsLater: 10,
    choices: [
      EventChoice('Look him up', [
        EventOutcome(
          'Forty trucks in nine cities. He never forgot who paid for the '
          'first one.',
          taps: 900,
        ),
        EventOutcome(
          'An envelope with every dollar plus interest, and free tacos for '
          'life.',
          taps: 80,
          happiness: 8,
        ),
        EventOutcome(
          'You see the truck for sale online. His number no longer works.',
          happiness: -6,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'billboard',
    title: 'A face on a billboard',
    text:
        'An old friend smiles down at you, next to a giant taco. You once '
        'refused to lend him money for his first food truck.',
    recalls: refusedLoanMemory,
    yearsLater: 10,
    choices: [
      EventChoice('Drive on', [
        EventOutcome('You are suddenly very hungry.', happiness: -3),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'doctor_was_right',
    mood: EventMood.bad,
    title: 'The doctor was right',
    text:
        'Years ago, you told the doctor it would pass. It did not. Now it has '
        'to be treated.',
    recalls: ignoredDoctorMemory,
    yearsLater: 5,
    choices: [
      EventChoice('Have the operation', costTaps: 900, [
        EventOutcome('You wake up to flowers and a large bill.', health: 5),
      ]),
      EventChoice('Rest for three months', [
        EventOutcome(
          'You learn the names of all the birds outside. Some of your strength '
          'does not come back.',
          health: -4,
          effect: _less,
          effectPercent: 30,
          effectDays: 90,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'suitcase',
    mood: EventMood.bad,
    title: 'A suitcase in the hall',
    text: '"You promised. Twice." She is not angry anymore, and that is worse.',
    needs: [partnerFlag],
    recalls: promiseMemory,
    recallTimes: 2,
    yearsLater: 2,
    choices: [
      EventChoice('Take a month off for her', costTaps: 540, [
        EventOutcome('You talk for three days. She unpacks.', happiness: 10),
      ]),
      EventChoice('Let her go', [
        EventOutcome(
          'No shouting. You divide the books, the plates and the money.',
          happiness: -15,
          cashPercent: -25,
          removeFlag: partnerFlag,
        ),
      ]),
      EventChoice('Ask her to stay', [
        EventOutcome('She stays. You both know it is the last time.'),
        EventOutcome(
          'She shakes her head. You divide the books, the plates and the '
          'money.',
          happiness: -30,
          cashPercent: -25,
          removeFlag: partnerFlag,
        ),
      ]),
    ],
  ),
  // The small ones.
  LifeEventSpec(
    id: 'wallet_client',
    mood: EventMood.good,
    title: 'A familiar face',
    text:
        'Your new client looks at you for a long time. "The bus. The wallet. '
        'That was you."',
    minRole: 1,
    recalls: walletReturnedMemory,
    yearsLater: 8,
    once: true,
    choices: [
      EventChoice('Shake his hand', [
        EventOutcome(
          'He signs without reading the contract.',
          taps: 180,
          happiness: 5,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'wallet_dinner',
    title: 'A story at dinner',
    text:
        "A client tells you how he once lost a whole month's rent on a bus. "
        'You remember that wallet.',
    minRole: 1,
    recalls: walletKeptMemory,
    yearsLater: 8,
    once: true,
    choices: [
      EventChoice('Tell him and pay it back', costTaps: 50, [
        EventOutcome(
          'He is quiet for a while. Then he orders dessert for two.',
          happiness: 10,
        ),
      ]),
      EventChoice('Say nothing', [
        EventOutcome('The food has no taste.', happiness: -5),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'boss_retires',
    mood: EventMood.good,
    title: 'Your old boss retires',
    text: 'He thanks only one person in his farewell speech. You.',
    recalls: loyalMemory,
    yearsLater: 6,
    once: true,
    choices: [
      EventChoice('Raise your glass', [
        EventOutcome(
          'The best clients ask for you now.',
          effect: _more,
          effectPercent: 10,
          effectDays: 200,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'old_puppy',
    title: 'The puppy with your name',
    text:
        'The shelter calls. The dog they once named after you is old now, and '
        'he needs a home.',
    recalls: puppyMemory,
    yearsLater: 8,
    once: true,
    choices: [
      EventChoice('Take him in', [
        EventOutcome(
          'You call your own name in the park. He comes running.',
          happiness: 10,
        ),
      ]),
      EventChoice('Send food', [
        EventOutcome('They send you a photo of an empty bowl.', happiness: 3),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'student_speech',
    mood: EventMood.good,
    title: 'His first big speech',
    text:
        'The student you once gave an afternoon is on a stage now, in front of '
        'a thousand people.',
    recalls: studentTimeMemory,
    yearsLater: 5,
    once: true,
    choices: [
      EventChoice('Listen', [
        EventOutcome(
          'He thanks three people. You are the second. His mother is the '
          'first.',
          happiness: 8,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'student_speech_check',
    mood: EventMood.good,
    title: 'His first big speech',
    text:
        'The student you once gave a check is on a stage now, in front of a '
        'thousand people.',
    recalls: studentCheckMemory,
    yearsLater: 5,
    once: true,
    choices: [
      EventChoice('Listen', [
        EventOutcome(
          'He thanks three people. You are the second. His mother is the '
          'first. Then he sends you a check of his own.',
          taps: 540,
          happiness: 8,
        ),
      ]),
    ],
  ),
  // The late moments.
  LifeEventSpec(
    id: 'right_hand',
    mood: EventMood.bad,
    title: 'Your right hand leaves',
    text:
        'She knows every client and every password. A competitor knows that '
        'too.',
    minRole: 5,
    minAge: 42,
    soon: true,
    once: true,
    needsTeam: true,
    choices: [
      EventChoice('Pay her what she is worth', costTaps: 360, [
        EventOutcome(
          'She stays, and asks why it took you so long.',
          happiness: 5,
        ),
      ]),
      EventChoice('Wish her luck', [
        EventOutcome(
          'You find out how much she really did.',
          effect: _less,
          effectPercent: 15,
          effectDays: 150,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'front_page',
    mood: EventMood.bad,
    title: 'Front page',
    text:
        'One of your people cheated a client. By breakfast, everyone knows '
        'your name.',
    minRole: 5,
    minAge: 44,
    soon: true,
    once: true,
    choices: [
      EventChoice('Admit it and pay', costTaps: 720, [
        EventOutcome(
          'It hurts for a week. Then new clients call, because you told the '
          'truth.',
          effect: _more,
          effectPercent: 15,
          effectDays: 200,
        ),
      ]),
      EventChoice('Say nothing', [
        EventOutcome('By Friday, everyone is angry at someone else.'),
        EventOutcome(
          'It gets worse every day.',
          effect: _less,
          effectPercent: 25,
          effectDays: 150,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'rival_offer',
    title: 'A number on a napkin',
    text:
        'Your rival slides it over the table. He wants to buy your biggest '
        'business.',
    minRole: 5,
    minAge: 46,
    soon: true,
    once: true,
    needsBusiness: true,
    choices: [
      EventChoice('Sell', [
        EventOutcome(
          'He shakes your hand a little too long.',
          sellsBusinessAt: 200,
        ),
      ]),
      EventChoice('Ask for more', [
        EventOutcome(
          'He turns the napkin over and writes a bigger number.',
          sellsBusinessAt: 300,
        ),
        EventOutcome('He takes his napkin and leaves.'),
      ]),
      EventChoice('Keep it', [
        EventOutcome('You keep the business and the napkin.', happiness: 5),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'mother',
    // Only after 45.
    mood: EventMood.bad,
    title: 'Your mother forgets the stove',
    text: 'The neighbor smelled the smoke. Your mother says it was nothing.',
    minRole: 5,
    minAge: 46,
    soon: true,
    once: true,
    choices: [
      EventChoice('Find her the best care', costTaps: 360, [
        EventOutcome(
          'She complains about the food. She has three new friends.',
          happiness: 5,
          right: 'She is safe there, and never alone.',
          wrong: 'It is not her home, and she knows it.',
        ),
      ]),
      EventChoice('Bring her home to you', [
        EventOutcome(
          'She rearranges your kitchen. You eat better than in years.',
          happiness: 10,
          effect: _less,
          effectPercent: 10,
          effectDays: 150,
          right: 'She is with her family.',
          wrong: 'She gave up her own home, and you gave up your evenings.',
        ),
      ]),
      EventChoice('Call her more often', [
        EventOutcome(
          'You call. You both know it is not enough.',
          happiness: -8,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'mayor',
    title: 'Run for mayor',
    text: 'Your hometown needs a mayor. The last one left through the window.',
    minRole: 5,
    minAge: 53,
    soon: true,
    once: true,
    choices: [
      EventChoice('Run', costTaps: 720, [
        EventOutcome(
          'You win! The first complaint arrives in four minutes.',
          happiness: 25,
        ),
        EventOutcome(
          'You lose to a man who promised free parking.',
          happiness: -5,
        ),
      ]),
      EventChoice('Stay out of it', [
        EventOutcome(
          'You complain about the new mayor like everyone else.',
          happiness: 3,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'child_job',
    title: '{Name} asks for a job',
    text:
        '"I can start on Monday." You have heard that sentence before. You '
        'said it.',
    minRole: 5,
    childFrom: 22,
    soon: true,
    once: true,
    needs: [kidsFlag],
    maxHurt: 3,
    choices: [
      EventChoice('Start at the bottom, like I did', [
        EventOutcome(
          '{Name} brings the coffee, and two good ideas.',
          happiness: 10,
        ),
      ]),
      EventChoice('Here is your own office', [
        EventOutcome(
          'It turns out to run in the family.',
          effect: _more,
          effectPercent: 15,
          effectDays: 200,
        ),
        EventOutcome(
          'The office now has a ping-pong table and no clients.',
          effect: _less,
          effectPercent: 10,
          effectDays: 150,
        ),
      ]),
      EventChoice('Better find your own way', [
        EventOutcome('{Name} nods and hangs up quickly.', happiness: -6),
        EventOutcome(
          'A year later, {Name} has a better job than you had at that age.',
          happiness: 8,
        ),
      ]),
    ],
  ),
];
