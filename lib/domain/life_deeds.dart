import 'life_event.dart';

/// What a choice says about a life once it is over, for the picture the
/// player can share.
final class Deed {
  const Deed(
    this.score,
    this.line, {
    this.headline,
    this.family = false,
    this.chosen = true,
    this.milestone = false,
  });

  /// How good (up to 100) or bad (down to -100) it was. The best and the
  /// worst decision of a life are the ones with the highest and the lowest
  /// score, whatever they earned or cost.
  final int score;

  /// The choice in the player's own words.
  final String line;

  /// A few words big enough for the top of the picture, if it can carry it.
  final String? headline;

  /// Whether it was about the child or the woman he met.
  final bool family;

  /// False for what happened to the player without a choice. It is part of
  /// the life, but never its best or worst decision.
  final bool chosen;

  /// Belongs in the story of the whole life, even when other decisions were
  /// better.
  final bool milestone;
}

/// A way to answer an event: its id, the number of the choice, and the
/// number of the outcome if only that one counts.
typedef DeedKey = (String event, int choice, int? outcome);

/// The choices worth telling. What is not here is too small to mention.
/// Choices and outcomes are numbered as in `life_event.dart` and
/// `later_events.dart`.
const Map<DeedKey, Deed> lifeDeeds = {
  // Her.
  ('meet', 0, 0): Deed(
    32,
    'Asked her out at the coffee shop',
    family: true,
    milestone: true,
  ),
  ('meet_dog', 0, 0): Deed(
    32,
    'Shared a sandwich with her and her dog',
    family: true,
    milestone: true,
  ),
  ('meet_train', 0, 0): Deed(
    32,
    'Talked to her on the last train home',
    family: true,
    milestone: true,
  ),
  ('meet_wrong_number', 0, 0): Deed(
    32,
    'Answered a wrong number. She made lasagna',
    family: true,
    milestone: true,
  ),
  ('meet_dance', 0, 0): Deed(
    32,
    'Took her hand at a dance class',
    family: true,
    milestone: true,
  ),
  ('wedding', 0, null): Deed(39, 'Married her', family: true, milestone: true),
  ('wedding', 1, null): Deed(
    39,
    'Married her, with two friends watching',
    family: true,
    milestone: true,
  ),
  ('argument', 0, null): Deed(
    34,
    'Switched off the phone for a weekend with her',
    family: true,
  ),
  ('suitcase', 0, null): Deed(
    64,
    'Dropped everything so she would stay',
    family: true,
  ),
  ('suitcase', 1, null): Deed(
    -84,
    'Let her go',
    headline: 'Let her go.',
    family: true,
  ),
  ('suitcase', 2, 1): Deed(
    -82,
    'Promised her twice to work less. She left',
    headline: 'She left.',
    family: true,
  ),
  // The child.
  (childEventId, 0, null): Deed(
    39,
    'Became a father',
    family: true,
    milestone: true,
  ),
  ('school_play', 0, null): Deed(
    46,
    'Sat in the front row at the school play',
    family: true,
  ),
  ('school_play', 1, null): Deed(
    -40,
    'Chose a meeting over the school play',
    headline: 'Missed the school play.',
    family: true,
  ),
  ('quiet_sunday', 0, null): Deed(
    62,
    'Drove to my child to say sorry',
    family: true,
  ),
  ('quiet_sunday', 1, null): Deed(
    -70,
    'Waited for a call instead of calling my child',
    headline: 'The phone never rings.',
    family: true,
  ),
  ('child_job', 0, null): Deed(
    33,
    'Made my child start at the bottom, like I did',
    family: true,
  ),
  ('child_job', 1, 1): Deed(
    -24,
    'Gave my child an office. It has a ping-pong table',
  ),
  ('child_job', 2, null): Deed(
    -52,
    'Told my child to find a job somewhere else',
    headline: 'Said no to my own child.',
    family: true,
  ),
  // Parents.
  ('mother', 0, null): Deed(44, 'Found my mother the best care'),
  ('mother', 1, null): Deed(60, 'Brought my mother home to live with me'),
  ('mother', 2, null): Deed(
    -58,
    'Knew my mother needed help, and only called',
    headline: 'Too busy for Mom.',
  ),
  ('parents_anniversary', 0, null): Deed(38, 'Sent my parents on a cruise'),
  // Health.
  ('health_scare', 0, null): Deed(36, 'Listened to the doctor in time'),
  ('health_scare', 2, null): Deed(
    -48,
    'Told the doctor it would pass',
    headline: 'Ignored the doctor.',
  ),
  ('burnout', 1, null): Deed(
    -32,
    'Worked through a burnout',
    headline: 'Never took a week off.',
  ),
  // Money and honor.
  ('wallet', 0, null): Deed(30, 'Returned a wallet full of cash'),
  ('wallet', 1, null): Deed(-36, 'Kept a wallet that was not mine'),
  ('wallet_dinner', 0, null): Deed(
    45,
    'Paid back the man whose wallet I had kept',
  ),
  ('wallet_dinner', 1, null): Deed(
    -46,
    'Kept a man\'s rent money and said nothing',
    headline: 'Kept a stranger\'s rent.',
  ),
  ('food_truck', 0, 0): Deed(
    66,
    'Lent a friend money. Now he owns forty trucks',
  ),
  ('food_truck', 0, 1): Deed(50, 'Lent a friend money. Free tacos for life'),
  ('food_truck', 0, 2): Deed(-38, 'Lent a friend money. Both are gone'),
  ('billboard', 0, null): Deed(
    -44,
    'Said no to a friend who is now on billboards',
  ),
  ('inheritance', 0, 1): Deed(58, 'Had a dusty painting valued: an original!'),
  ('partnership', 0, 0): Deed(54, 'Backed an old colleague. It took off'),
  ('partnership', 0, 1): Deed(
    -37,
    'Backed an old colleague. Bankrupt by spring',
  ),
  ('auction', 0, 0): Deed(52, 'Bought an ugly painting: a masterpiece!'),
  ('auction', 0, 1): Deed(
    -30,
    'Bought a fake painting. It hangs in the bathroom',
  ),
  ('front_page', 0, null): Deed(43, 'Told the truth when it was expensive'),
  ('front_page', 1, 1): Deed(
    -50,
    'Said nothing when my company cheated a client',
    headline: 'Lost my good name.',
  ),
  ('rival_offer', 1, 0): Deed(48, 'Made my rival pay far too much'),
  ('right_hand', 1, null): Deed(-34, 'Let the best person in my team go'),
  ('mayor', 0, 0): Deed(56, 'Ran for mayor and won'),
  ('mayor', 0, 1): Deed(-22, 'Lost an election to free parking'),
  ('viral', 0, 0): Deed(14, 'Went viral and sold mugs'),
  // The small things.
  ('marathon', 0, 0): Deed(32, 'Finished a marathon. Not first'),
  ('marathon', 0, 1): Deed(-16, 'Ran a marathon. My knee did not'),
  ('volunteer', 0, null): Deed(31, 'Spent my weekends with forty dogs'),
  ('class_talk', 1, null): Deed(37, 'Bought my old school new computers'),
  ('young_founder', 0, null): Deed(35, 'Gave a student an afternoon'),
  ('statue', 1, null): Deed(
    42,
    'Turned down a statue and asked for a playground',
  ),
  ('grey_hair', 1, 1): Deed(-18, 'Dyed my hair. It came out purple'),
  ('storm', 1, 1): Deed(-20, 'Fixed a hole in the house with tape'),
  ('new_hobby', 2, null): Deed(-26, 'Worked on my only free Saturday'),
  ('letter', 0, null): Deed(28, 'Wrote back to my 18-year-old self'),
  // Hard times.
  (deployedEventId, 0, 0): Deed(
    -95,
    'Forced into the war. Came home months later',
    chosen: false,
  ),
  ('war_friend', 0, null): Deed(61, 'Helped a friend get out'),
  ('aid_parcel', 1, null): Deed(
    57,
    'Gave our aid parcel to the family downstairs',
  ),
  ('job_offer', 0, null): Deed(40, 'Took the job after being laid off'),
  ('balcony', 0, null): Deed(33, 'Played a pan on the balcony'),
  ('fever', 1, null): Deed(-42, 'Worked through the fever'),
  ('ai_mistake', 0, 0): Deed(47, 'Fixed what the machine got wrong'),
};
