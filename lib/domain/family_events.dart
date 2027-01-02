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
        'Your best client, in the left leg. He wants the dog gone. Your child '
        'is at summer camp.',
    mayComeBack: true,
    often: true,
    once: true,
    childFrom: 6,
    childTo: 12,
    needs: [kidsFlag],
    without: [kidsGrownFlag],
    choices: [
      EventChoice('Give the dog away', [
        EventOutcome(
          'The client stays. You say the dog ran away. Your child puts up '
          'forty posters.',
          taps: 500,
          childHurt: 2,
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
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'hospital_call',
    mood: EventMood.bad,
    title: 'A call from the hospital',
    text:
        "Your child's appendix has to come out tonight. Grandma is there. The "
        'contract of the year will be signed in an hour.',
    mayComeBack: true,
    often: true,
    once: true,
    childFrom: 6,
    childTo: 17,
    needs: [kidsFlag],
    without: [kidsGrownFlag],
    choices: [
      EventChoice('Sign first, then drive', [
        EventOutcome(
          'You arrive at 2 in the morning. Your child had asked for you '
          'three times.',
          taps: 900,
          happiness: -6,
          childHurt: 3,
        ),
      ]),
      EventChoice('Drive there now', [
        EventOutcome(
          'The client signs with someone else. Yours is the first face your '
          'child sees.',
          happiness: 8,
          childHurt: -2,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'move_away',
    title: 'A bigger job, far away',
    text:
        'Much better pay, in a city you do not know. Your child has just made '
        'the first real friends.',
    mayComeBack: true,
    often: true,
    once: true,
    childFrom: 8,
    childTo: 15,
    needs: [kidsFlag],
    without: [kidsGrownFlag],
    choices: [
      EventChoice('Take it and move', [
        EventOutcome(
          'A bigger house, a new school. Your child eats lunch alone until '
          'spring.',
          effect: _more,
          effectPercent: 25,
          effectDays: 250,
          childHurt: 2,
        ),
      ]),
      EventChoice('Turn it down', [
        EventOutcome(
          'You never tell your child what you said no to.',
          happiness: 4,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'boarding_school',
    title: 'The best school in the country',
    text:
        'It is four hours away. You are never home before nine anyway, and '
        'the teachers there are.',
    mayComeBack: true,
    often: true,
    once: true,
    childFrom: 10,
    childTo: 14,
    needs: [kidsFlag],
    without: [kidsGrownFlag],
    choices: [
      EventChoice('Send your child there', costTaps: 200, [
        EventOutcome(
          'Perfect grades. The letters home get shorter every month.',
          effect: _more,
          effectPercent: 20,
          effectDays: 250,
          childHurt: 2,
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
        'A big magazine loves your story. It only needs something personal, '
        "like your child's panic attacks.",
    mayComeBack: true,
    often: true,
    once: true,
    childFrom: 11,
    childTo: 17,
    needs: [kidsFlag],
    without: [kidsGrownFlag],
    choices: [
      EventChoice('Tell them about it', [
        EventOutcome(
          'It is a moving article. The whole school reads it.',
          effect: _more,
          effectPercent: 20,
          effectDays: 200,
          childHurt: 2,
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
        'Your child has barely spoken for weeks. The diary is on the bed, and '
        'nobody is home.',
    mayComeBack: true,
    often: true,
    once: true,
    childFrom: 12,
    childTo: 16,
    needs: [kidsFlag],
    without: [kidsGrownFlag],
    choices: [
      EventChoice('Read it', [
        EventOutcome(
          'You find out about the bullies, and you stop them. Your child only '
          'remembers that you read it.',
          happiness: 5,
          childHurt: 1,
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
          'It takes an hour of silence. Then your child tells you everything.',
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
        'Your car, a fence, and your child behind the wheel. They can keep '
        'your child overnight, or you can come.',
    mayComeBack: true,
    often: true,
    once: true,
    childFrom: 15,
    childTo: 18,
    needs: [kidsFlag],
    without: [kidsGrownFlag],
    choices: [
      EventChoice('Let them keep your child', [
        EventOutcome(
          'You meant it as a lesson. Your child learned who does not come.',
          childHurt: 2,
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
    id: 'college_fund',
    title: 'The college fund',
    text:
        'A deal that cannot fail, but only until tonight. The only money you '
        "can move that fast is your child's college fund.",
    mayComeBack: true,
    often: true,
    once: true,
    childFrom: 16,
    childTo: 18,
    needs: [kidsFlag],
    without: [kidsGrownFlag],
    choices: [
      EventChoice('Borrow it for a week', [
        EventOutcome(
          'It doubles. You put the money back and never mention it.',
          taps: 1000,
        ),
        EventOutcome(
          'The deal fails. Your child finds out on the first day of college, '
          'when the payment does not go through.',
          happiness: -10,
          childHurt: 3,
        ),
      ]),
      EventChoice('Do not touch it', [
        EventOutcome('You sleep well. Most of the night.', happiness: 3),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'art_school',
    title: 'Not the family business',
    text:
        'You already printed the business cards: "and Child". Your child '
        'wants to go to art school.',
    mayComeBack: true,
    often: true,
    once: true,
    childFrom: 17,
    childTo: 19,
    needs: [kidsFlag],
    without: [kidsGrownFlag],
    choices: [
      EventChoice('Pay only for business school', [
        EventOutcome(
          'Your child works for you now, and gives away the paints.',
          effect: _more,
          effectPercent: 15,
          effectDays: 250,
          childHurt: 2,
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
          'Your child paints at night and waits tables by day.',
          happiness: -2,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'wrong_love',
    title: 'The wrong one',
    text:
        'Your child is in love with someone who has no job, no plan and your '
        'favorite jacket.',
    mayComeBack: true,
    often: true,
    once: true,
    childFrom: 18,
    childTo: 23,
    needs: [kidsFlag],
    without: [kidsGrownFlag],
    choices: [
      EventChoice('Offer money to disappear', costTaps: 300, [
        EventOutcome(
          'It works. Your child cries for a month and never finds out why.',
          happiness: 4,
        ),
        EventOutcome(
          'It works. Then your child finds the check with your name on it.',
          weight: 2,
          childHurt: 3,
        ),
      ]),
      EventChoice('Invite them both to dinner', [
        EventOutcome(
          'The jacket comes back, with a stain. You start to like the kid.',
          happiness: 5,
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
        '"You were never here. And when you were, you were on the phone." It '
        'is quiet upstairs now.',
    soon: true,
    once: true,
    childFrom: 13,
    minHurt: 3,
    needs: [kidsFlag],
    without: [kidsGrownFlag],
    choices: [
      EventChoice('Explain who pays for all this', [
        EventOutcome(
          'You are right about the money. Nobody asked about the money.',
          happiness: -5,
          childHurt: 1,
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
    often: true,
    mood: EventMood.bad,
    title: 'An empty room',
    text: 'The last box is in the car. Your child does not look back.',
    minAge: 56,
    soon: true,
    once: true,
    minHurt: 5,
    needs: [kidsFlag],
    without: [kidsGrownFlag],
    choices: [
      EventChoice('Offer to pay the rent', costTaps: 250, [
        EventOutcome(
          'You send it every month. Every month, it comes back.',
          happiness: -8,
          addFlag: kidsGrownFlag,
        ),
      ]),
      EventChoice('Stand in the door', [
        EventOutcome(
          'You stand there long after the car is gone.',
          happiness: -12,
          addFlag: kidsGrownFlag,
        ),
      ]),
    ],
  ),
  LifeEventSpec(
    id: 'did_it_for_you',
    title: '"I did it for you"',
    text:
        'You finally say it, over coffee. Your child looks at the cup. "I '
        'know. I never asked you to."',
    minAge: 57,
    soon: true,
    once: true,
    minHurt: 2,
    maxHurt: 4,
    needs: [kidsGrownFlag],
    choices: [
      EventChoice('Name everything you missed', [
        EventOutcome(
          'The list is long. Your child adds two things, and orders another '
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
    often: true,
    mood: EventMood.good,
    title: "Your child's wedding",
    text:
        'Your child taps a glass and looks at you. "I want to say something '
        'about my dad."',
    minAge: 58,
    soon: true,
    once: true,
    maxHurt: 4,
    needs: [kidsGrownFlag],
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
    often: true,
    mood: EventMood.bad,
    title: 'Photos of a wedding',
    text:
        'Your child got married last Saturday. You see the photos online. '
        'Your chair is not even empty. There is no chair.',
    minAge: 58,
    soon: true,
    once: true,
    minHurt: 5,
    needs: [kidsGrownFlag],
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
    mood: EventMood.bad,
    title: 'A very small stranger',
    text:
        "You are a grandfather. You find out from a neighbor's phone. The "
        'baby has your nose.',
    minAge: 61,
    soon: true,
    once: true,
    minHurt: 5,
    needs: [kidsGrownFlag],
    choices: [
      EventChoice('Ask for the photo', [
        EventOutcome('You keep it in your wallet.', happiness: -12),
      ]),
    ],
  ),
];
