import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// The crop is what every cut becomes in old age.
enum HairCut { messy, crop, sidePart, quiff, brushUp, waves, swept }

/// What the character wears in one career role.
@immutable
class CharacterLook {
  const CharacterLook({
    required this.age,
    required this.top,
    required this.trousers,
    required this.shoes,
    required this.hair,
    this.jacket,
    this.tie,
    this.vest,
    this.hoodie = false,
    this.lanyard = false,
    this.backpack = false,
    this.rolledSleeves = false,
    this.badge = false,
    this.glasses = false,
    this.coffee = false,
    this.sneakers = false,
    this.pocketSquare,
    this.watch,
  });

  /// Age in years: the face gets longer and lined and the hair grey, but
  /// always clean-shaven.
  final int age;

  /// The hoodie or the shirt.
  final Color top;
  final Color trousers;
  final Color shoes;
  final HairCut hair;
  final Color? jacket;
  final Color? tie;
  final Color? vest;
  final bool hoodie;
  final bool lanyard;
  final bool backpack;
  final bool rolledSleeves;
  final bool badge;
  final bool glasses;
  final bool coffee;
  final bool sneakers;
  final Color? pocketSquare;
  final Color? watch;

  /// What the character wears as a [role]; the age is the usual one for the
  /// role, if not given.
  static CharacterLook of(String role, {int? age}) {
    final look = _looks[role] ?? _looks['Trainee']!;
    return age == null || age == look.age ? look : look._aged(age);
  }

  CharacterLook _aged(int age) => CharacterLook(
    age: age,
    top: top,
    trousers: trousers,
    shoes: shoes,
    hair: hair,
    jacket: jacket,
    tie: tie,
    vest: vest,
    hoodie: hoodie,
    lanyard: lanyard,
    backpack: backpack,
    rolledSleeves: rolledSleeves,
    badge: badge,
    glasses: glasses,
    coffee: coffee,
    sneakers: sneakers,
    pocketSquare: pocketSquare,
    watch: watch,
  );

  static const Color _white = Color(0xFFF8FAFC);
  static const Color _gold = Color(0xFFFBBF24);

  /// One look for each career role, from Trainee to Executive: from a hoodie
  /// and a visitor lanyard up to a black suit and a gold tie.
  static const Map<String, CharacterLook> _looks = {
    'Trainee': CharacterLook(
      age: 18,
      top: Color(0xFF14B8A6),
      trousers: Color(0xFF3F5B8C),
      shoes: Color(0xFFF43F5E),
      hair: HairCut.messy,
      hoodie: true,
      lanyard: true,
      backpack: true,
      sneakers: true,
    ),
    'Junior': CharacterLook(
      age: 19,
      top: Color(0xFF60B8F5),
      trousers: Color(0xFFC9A271),
      shoes: Color(0xFFF8FAFC),
      hair: HairCut.messy,
      rolledSleeves: true,
      badge: true,
      sneakers: true,
    ),
    'Middle': CharacterLook(
      age: 22,
      top: _white,
      trousers: Color(0xFF35425E),
      shoes: Color(0xFF7C4A2D),
      hair: HairCut.brushUp,
      tie: Color(0xFF2563EB),
      glasses: true,
      coffee: true,
    ),
    'Senior': CharacterLook(
      age: 24,
      top: _white,
      trousers: Color(0xFF5B6478),
      shoes: Color(0xFF5B3522),
      hair: HairCut.sidePart,
      jacket: Color(0xFF6E788E),
      tie: Color(0xFFE11D48),
    ),
    'Partner': CharacterLook(
      age: 29,
      top: _white,
      trousers: Color(0xFF2F4A46),
      shoes: Color(0xFF4A2A1B),
      hair: HairCut.quiff,
      jacket: Color(0xFF38605A),
      tie: Color(0xFFB45309),
      pocketSquare: Color(0xFFFDE68A),
      watch: Color(0xFFCBD5E1),
    ),
    'General Partner': CharacterLook(
      age: 37,
      top: _white,
      trousers: Color(0xFF223C8F),
      shoes: Color(0xFF3B2216),
      hair: HairCut.waves,
      jacket: Color(0xFF2A4BB0),
      vest: Color(0xFF3B62D6),
      tie: Color(0xFF8B5CF6),
      pocketSquare: _white,
      watch: _gold,
    ),
    'Executive': CharacterLook(
      age: 52,
      top: _white,
      trousers: Color(0xFF1C2130),
      shoes: Color(0xFF11131C),
      hair: HairCut.swept,
      jacket: Color(0xFF262C3F),
      tie: _gold,
      pocketSquare: _gold,
      watch: _gold,
    ),
  };
}
