import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'character_look.dart';

/// How the character stands and looks at one moment. Animations mix poses
/// with [lerp] and small offsets; the painter works out elbows and knees.
///
/// Lengths are in drawing units: the character is about 240 tall, stands on
/// y = 0, and up is negative. Hands are placed relative to the hips, so they
/// move along when the body leans.
@immutable
class CharacterPose {
  const CharacterPose({
    this.lift = 0,
    this.crouch = 0,
    this.sway = 0,
    this.lean = 0,
    this.headTilt = 0,
    this.headTurn = 0.55,
    this.headDrop = 0,
    this.leftHand = const Offset(-39, 10),
    this.rightHand = const Offset(39, 10),
    this.leftFoot = const Offset(-19, 0),
    this.rightFoot = const Offset(19, 0),
    this.eyesOpen = 0.9,
    this.joy = 0,
    this.smile = 0.6,
    this.mouthOpen = 0,
    this.browLift = 0,
    this.gaze = Offset.zero,
  });

  /// Height above the floor, feet included: a jump.
  final double lift;

  /// How far the hips sink while the feet stay in place.
  final double crouch;

  /// Hips moved sideways over the feet.
  final double sway;

  /// The upper body turned around the hips, in radians.
  final double lean;

  /// The head turned around the neck, in radians.
  final double headTilt;

  /// Where the face points: -1 left, 0 at the player, 1 right.
  final double headTurn;

  /// The head sunk between the shoulders.
  final double headDrop;

  final Offset leftHand;
  final Offset rightHand;
  final Offset leftFoot;
  final Offset rightFoot;

  /// 0 closed, 1 open.
  final double eyesOpen;

  /// Above 0.5 the eyes are closed with joy, in happy arcs.
  final double joy;

  /// -1 sad, 1 a wide smile.
  final double smile;
  final double mouthOpen;

  /// Raised eyebrows above 0, a determined frown below.
  final double browLift;

  /// Where the pupils look, from -1 to 1 both ways.
  final Offset gaze;

  /// Standing at ease, a hand resting at each side.
  static const CharacterPose idle = CharacterPose();

  /// Standing at ease with whatever [look] has in hand.
  static CharacterPose idleFor(CharacterLook look) =>
      look.coffee ? _withCoffee : idle;
  static const CharacterPose _withCoffee = CharacterPose(
    rightHand: Offset(52, -42),
  );

  /// Both fists up, laughing.
  static const CharacterPose cheer = CharacterPose(
    leftHand: Offset(-63, -112),
    rightHand: Offset(63, -112),
    leftFoot: Offset(-24, 0),
    rightFoot: Offset(24, 0),
    headTurn: 0.25,
    headTilt: -0.05,
    joy: 1,
    smile: 1,
    mouthOpen: 1,
    browLift: 1,
  );

  CharacterPose copyWith({
    double? lift,
    double? crouch,
    double? sway,
    double? lean,
    double? headTilt,
    double? headTurn,
    double? headDrop,
    Offset? leftHand,
    Offset? rightHand,
    Offset? leftFoot,
    Offset? rightFoot,
    double? eyesOpen,
    double? joy,
    double? smile,
    double? mouthOpen,
    double? browLift,
    Offset? gaze,
  }) => CharacterPose(
    lift: lift ?? this.lift,
    crouch: crouch ?? this.crouch,
    sway: sway ?? this.sway,
    lean: lean ?? this.lean,
    headTilt: headTilt ?? this.headTilt,
    headTurn: headTurn ?? this.headTurn,
    headDrop: headDrop ?? this.headDrop,
    leftHand: leftHand ?? this.leftHand,
    rightHand: rightHand ?? this.rightHand,
    leftFoot: leftFoot ?? this.leftFoot,
    rightFoot: rightFoot ?? this.rightFoot,
    eyesOpen: eyesOpen ?? this.eyesOpen,
    joy: joy ?? this.joy,
    smile: smile ?? this.smile,
    mouthOpen: mouthOpen ?? this.mouthOpen,
    browLift: browLift ?? this.browLift,
    gaze: gaze ?? this.gaze,
  );

  static CharacterPose lerp(CharacterPose a, CharacterPose b, double t) {
    if (t == 0) return a;
    if (t == 1) return b;
    double d(double x, double y) => x + (y - x) * t;
    Offset o(Offset x, Offset y) => x + (y - x) * t;
    return CharacterPose(
      lift: d(a.lift, b.lift),
      crouch: d(a.crouch, b.crouch),
      sway: d(a.sway, b.sway),
      lean: d(a.lean, b.lean),
      headTilt: d(a.headTilt, b.headTilt),
      headTurn: d(a.headTurn, b.headTurn),
      headDrop: d(a.headDrop, b.headDrop),
      leftHand: o(a.leftHand, b.leftHand),
      rightHand: o(a.rightHand, b.rightHand),
      leftFoot: o(a.leftFoot, b.leftFoot),
      rightFoot: o(a.rightFoot, b.rightFoot),
      eyesOpen: d(a.eyesOpen, b.eyesOpen),
      joy: d(a.joy, b.joy),
      smile: d(a.smile, b.smile),
      mouthOpen: d(a.mouthOpen, b.mouthOpen),
      browLift: d(a.browLift, b.browLift),
      gaze: o(a.gaze, b.gaze),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CharacterPose &&
      other.lift == lift &&
      other.crouch == crouch &&
      other.sway == sway &&
      other.lean == lean &&
      other.headTilt == headTilt &&
      other.headTurn == headTurn &&
      other.headDrop == headDrop &&
      other.leftHand == leftHand &&
      other.rightHand == rightHand &&
      other.leftFoot == leftFoot &&
      other.rightFoot == rightFoot &&
      other.eyesOpen == eyesOpen &&
      other.joy == joy &&
      other.smile == smile &&
      other.mouthOpen == mouthOpen &&
      other.browLift == browLift &&
      other.gaze == gaze;

  @override
  int get hashCode => Object.hash(
    lift,
    crouch,
    sway,
    lean,
    headTilt,
    headTurn,
    headDrop,
    leftHand,
    rightHand,
    leftFoot,
    rightFoot,
    eyesOpen,
    joy,
    smile,
    mouthOpen,
    browLift,
    gaze,
  );
}
