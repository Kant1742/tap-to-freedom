import 'booster.dart';
import 'life_event.dart';

const _more = TimedEffectKind.tapMore;
const _less = TimedEffectKind.tapLess;

/// Choices a child may never forgive, and what comes of them. The tempting
/// answer pays well and can be defended; it has a [EventOutcome.childHurt].
/// The last free answer, which the clock gives, never hurts the child.
const List<LifeEventSpec> familyEvents = [
  LifeEventSpec(
    id: 'dog_bite',
    title: 'The dog bit a client',
    text:
        'Your best client, in the left leg. He wants the dog gone. {Name} '
        'is at summer camp.',
    mayComeBack: true,
    often: true,
    once: true,
    childFrom: 6,
    childTo: 12,
    needs: [kidsFlag],
    choices: [
      EventChoice('Give the dog away', [
        EventOutcome(
          'The client stays. You say the dog ran away. {Name} puts up forty '
          'posters.',
          taps: 500,
          childHurt: 2,
          right:
              'That client pays the bills, and a dog that bites is a real '
              'risk.',
          wrong:
              '{He} lost a friend, and still waits for the dog to come home.',
        ),
      ]),
      EventChoice('Keep the dog, lose the client', [
        EventOutcome(
          'The dog sleeps on your shoes that night.',
          happiness: 5,
          effect: _less,
          effectPercent: 10,
          effectDays: 60,
          childHurt: -1,
          right: '{Name} saw that family is not for sale.',
          wrong: 'Someone was hurt, and it could happen again.',
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'hospital_call',
    mood: EventMood.bad,
    title: 'A call from the hospital',
    text:
        "{Name}'s appendix has to come out tonight. The whole family is "
        'there. The contract of the year will be signed in an hour.',
    mayComeBack: true,
    often: true,
    once: true,
    childFrom: 6,
    childTo: 17,
    needs: [kidsFlag],
    choices: [
      EventChoice('Sign first, then drive', [
        EventOutcome(
          'You arrive at 2 in the morning. {He} had asked for you three '
          'times.',
          taps: 900,
          happiness: -6,
          childHurt: 3,
          right:
              'The surgeon did not need you, and the contract pays for a lot.',
          wrong: '{He} was scared, and you were the only one missing.',
        ),
      ]),
      EventChoice('Drive there now', [
        EventOutcome(
          'The client signs with someone else. Yours is the first face {he} '
          'sees.',
          happiness: 8,
          childHurt: -2,
          right:
              'In ten years nobody remembers the contract. {Name} will '
              'remember tonight.',
          wrong: 'You worked on it for a year, and lost it in an hour.',
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'move_away',
    title: 'A bigger job, two hours away',
    text:
        'The pay is much better, but you would have to move. {Name} has just '
        'made {his} first real friends.',
    mayComeBack: true,
    often: true,
    once: true,
    childFrom: 8,
    childTo: 15,
    needs: [kidsFlag],
    choices: [
      EventChoice('Take it and move', [
        EventOutcome(
          'A bigger house, a new school. {Name} eats lunch alone until '
          'spring.',
          effect: _more,
          effectPercent: 25,
          effectDays: 250,
          childHurt: 2,
          right: 'Better pay means fewer worries for the whole family.',
          wrong: 'You got a new job. {Name} lost every friend at once.',
        ),
      ]),
      EventChoice('Turn it down', [
        EventOutcome(
          'You never tell {him} what you said no to.',
          happiness: 4,
          right: '{He} gets to grow up with the same friends.',
          wrong: 'It was a lot of money, and nobody will ever thank you.',
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'boarding_school',
    title: 'The best school in the country',
    text:
        'It is four hours away, and somebody there helps with homework every '
        'evening. You are never home before nine.',
    mayComeBack: true,
    often: true,
    once: true,
    childFrom: 10,
    childTo: 14,
    needs: [kidsFlag],
    choices: [
      EventChoice('Send {him} there', costTaps: 200, [
        EventOutcome(
          'Perfect grades, short letters. A year later {he} moves back home, '
          'and knocks before {he} comes in.',
          effect: _more,
          effectPercent: 20,
          effectDays: 250,
          childHurt: 2,
          right: 'Better teachers, and someone there every evening.',
          wrong: 'Even the best school can feel like being sent away.',
        ),
      ]),
      EventChoice('Come home earlier instead', [
        EventOutcome(
          'You learn to cook three dishes. One of them is good.',
          happiness: 6,
          effect: _less,
          effectPercent: 10,
          effectDays: 120,
          childHurt: -1,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'cover_story',
    title: 'You on the cover',
    text:
        'A big magazine wants you on the cover, if it can print the funny '
        'story you told at lunch: the love letter {Name} wrote and never '
        'sent.',
    mayComeBack: true,
    often: true,
    once: true,
    minRole: 3,
    childFrom: 11,
    childTo: 17,
    needs: [kidsFlag],
    choices: [
      EventChoice('Let them print it', [
        EventOutcome(
          'It is a charming article. {His} whole school reads it.',
          effect: _more,
          effectPercent: 20,
          effectDays: 200,
          childHurt: 2,
          right: 'Readers love a boss who sounds like a real dad.',
          wrong: 'It was not your story to tell.',
        ),
      ]),
      EventChoice('Talk only about work', [
        EventOutcome('Page 64, next to an ad for socks.', taps: 60),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'open_diary',
    mood: EventMood.bad,
    title: 'An open diary',
    text:
        '{Name} has barely spoken for weeks. {His} diary is on the bed, and '
        'nobody is home.',
    mayComeBack: true,
    often: true,
    once: true,
    childFrom: 12,
    childTo: 16,
    needs: [kidsFlag],
    choices: [
      EventChoice('Read it', [
        EventOutcome(
          'You find out about the bullies, and you stop them. {Name} only '
          'remembers that you read it.',
          happiness: 5,
          childHurt: 1,
          right: 'You found out in time to help.',
          wrong: 'It was the only private place {he} had.',
        ),
        EventOutcome(
          'A crush and a bad poem. You put it back the wrong way around.',
          happiness: 3,
          childHurt: 1,
        ),
      ]),
      EventChoice('Close it, and ask tonight', [
        EventOutcome('"I\'m fine." You do not sleep much.', happiness: -6),
        EventOutcome(
          'It takes an hour of silence. Then {he} tells you everything.',
          happiness: 6,
          childHurt: -1,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'police_call',
    mood: EventMood.bad,
    title: 'A call from the police',
    text:
        'Your car, a fence, and {Name} behind the wheel. They can keep '
        '{him} overnight, or you can come.',
    mayComeBack: true,
    often: true,
    once: true,
    childFrom: 15,
    childTo: 18,
    needs: [kidsFlag],
    choices: [
      EventChoice('Let them keep {him}', [
        EventOutcome(
          'You meant it as a lesson. {He} learned who does not come.',
          childHurt: 2,
          right: 'Some lessons only work when nobody comes to the rescue.',
          wrong: '{He} was scared, and you were the one {he} called.',
        ),
      ]),
      EventChoice('Send the best lawyer', costTaps: 400, [
        EventOutcome('No record. Also, no thank-you.'),
      ]),
      EventChoice('Drive there yourself', [
        EventOutcome(
          'You drive home without a word. At the door: "Thanks, Dad."',
          energy: -80,
          childHurt: -1,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'art_school',
    title: 'Not the family business',
    text:
        'You always wanted {Name} to run the company one day. The business '
        'cards are ready: "{Name}, Vice President." But {he} wants to go to '
        'art school.',
    mayComeBack: true,
    often: true,
    once: true,
    childFrom: 17,
    childTo: 19,
    needs: [kidsFlag],
    choices: [
      EventChoice('Pay only for business school', [
        EventOutcome(
          '{Name} gives away {his} paints, and spends every summer in your '
          'office.',
          effect: _more,
          effectPercent: 15,
          effectDays: 250,
          childHurt: 2,
          right: 'You wanted {his} life to be easier than an artist\'s.',
          wrong: "It was your dream, not {Name}'s.",
        ),
      ]),
      EventChoice('Pay for art school', costTaps: 500, [
        EventOutcome(
          'The first painting is of you. You look tired in it.',
          happiness: 12,
          childHurt: -2,
        ),
      ]),
      EventChoice('Say yes, but not with your money', [
        EventOutcome(
          '{Name} paints at night and waits tables by day.',
          happiness: -2,
          right: 'What you work for yourself, you value more.',
          wrong: 'You could afford it, and {he} knows.',
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'wrong_love',
    daughterOnly: true,
    title: 'The wrong man',
    text:
        '{Name} is in love. Her new boyfriend has no job and no plan, and '
        'he stole your favorite jacket.',
    mayComeBack: true,
    often: true,
    once: true,
    childFrom: 18,
    childTo: 23,
    needs: [kidsFlag],
    choices: [
      EventChoice('Offer him money to disappear', costTaps: 300, [
        EventOutcome(
          'He takes it and goes. {Name} cries for a month and never finds '
          'out why.',
          happiness: 8,
          right: 'You may have saved her years with the wrong man.',
          wrong: 'You decided for her, and now you have to lie to her forever.',
        ),
        EventOutcome(
          'He takes it and goes. Then {Name} finds the check with your name '
          'on it.',
          weight: 2,
          childHurt: 3,
          right: 'You wanted to protect your daughter.',
          wrong: 'You decided whom she may love.',
        ),
      ]),
      EventChoice('Invite them both to dinner', [
        EventOutcome(
          'The jacket comes back, with a stain. You start to like him.',
          happiness: 5,
          childHurt: -1,
        ),
        EventOutcome(
          'He eats for two, and calls you "Dad" before dessert.',
          happiness: -8,
          childHurt: -1,
        ),
      ]),
    ],
  ),
  // What comes of it.
  LifeEventSpec(
    id: 'slammed_door',
    mood: EventMood.bad,
    title: 'A slammed door',
    text:
        '"You are never home. And when you are, you are on the phone." '
        '{Name} runs upstairs.',
    soon: true,
    once: true,
    childFrom: 13,
    childTo: 19,
    minHurt: 3,
    needs: [kidsFlag],
    choices: [
      EventChoice('Explain who pays for all this', [
        EventOutcome(
          'You talk about money for ten minutes. {He} never asked for money.',
          happiness: -5,
          childHurt: 1,
          right: 'Somebody has to pay the bills.',
          wrong: '{He} did not want more money. {He} wanted you at home more.',
        ),
      ]),
      EventChoice('Go up and say you are sorry', [
        EventOutcome(
          'You are home at five for two months. It starts to help.',
          effect: _less,
          effectPercent: 15,
          effectDays: 60,
          childHurt: -2,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'kids_leave_cold',
    // At once, so it does not wait for other events for years.
    urgent: true,
    mood: EventMood.bad,
    title: 'An empty room',
    text: 'The last box is in the car. {Name} does not look back.',
    childFrom: 20,
    without: [kidsGrownFlag],
    milestone: ChildMilestone.leavesHome,
    minHurt: 5,
    needs: [kidsFlag],
    choices: [
      EventChoice('Offer to pay the rent', costTaps: 250, [
        EventOutcome(
          'You send it every month. Every month, it comes back.',
          happiness: -8,
        ),
      ]),
      EventChoice('Stand in the door', [
        EventOutcome(
          'You stand there long after the car is gone.',
          happiness: -12,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'did_it_for_you',
    title: '"I did it for you"',
    text:
        'You finally say it, over coffee. {Name} looks at the cup. "I know. '
        'I never asked you to."',
    childFrom: 23,
    soon: true,
    once: true,
    minHurt: 2,
    maxHurt: 4,
    needs: [kidsFlag],
    choices: [
      EventChoice('Name everything you missed', [
        EventOutcome(
          'The list is long. {Name} adds two things, and orders another '
          'coffee.',
          happiness: 10,
          childHurt: -3,
        ),
      ]),
      EventChoice('Talk about the weather', [
        EventOutcome('It will rain on Thursday.', happiness: -6),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'wedding_toast',
    milestone: ChildMilestone.wedding,
    often: true,
    mood: EventMood.good,
    title: "{Name}'s wedding",
    text:
        '{Name} taps a glass and looks at you. "I want to say something '
        'about my dad."',
    childFrom: 25,
    soon: true,
    once: true,
    maxHurt: 4,
    needs: [kidsFlag],
    choices: [
      EventChoice('Hold your breath', [
        EventOutcome(
          '"He was busy. But he came." You need a napkin.',
          happiness: 25,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'not_invited',
    milestone: ChildMilestone.wedding,
    often: true,
    mood: EventMood.bad,
    title: 'Photos of a wedding',
    text:
        '{Name} got married last Saturday. You see the photos online. Your '
        'chair is not even empty. There is no chair.',
    childFrom: 25,
    soon: true,
    once: true,
    minHurt: 5,
    needs: [kidsFlag],
    choices: [
      EventChoice('Send a very big check', costTaps: 700, [
        EventOutcome(
          'It comes back, torn in two.',
          happiness: -20,
          addFlag: notInvitedFlag,
        ),
      ]),
      EventChoice('Write down everything you did wrong', [
        EventOutcome(
          'Three weeks later, one line: "I read it. Give me time."',
          happiness: -5,
          childHurt: -3,
          addFlag: notInvitedFlag,
        ),
        EventOutcome(
          'Nobody writes back.',
          happiness: -20,
          addFlag: notInvitedFlag,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'grandchild_unseen',
    milestone: ChildMilestone.grandchild,
    mood: EventMood.bad,
    title: 'A very small stranger',
    text:
        '{Name} has a baby. You find out from a photo on a neighbor\'s phone. '
        'The baby has your nose.',
    childFrom: 28,
    soon: true,
    once: true,
    minHurt: 5,
    needs: [kidsFlag],
    choices: [
      EventChoice('Ask for the photo', [
        EventOutcome('You keep it in your wallet.', happiness: -12),
      ]),
    ],
  ),
];
