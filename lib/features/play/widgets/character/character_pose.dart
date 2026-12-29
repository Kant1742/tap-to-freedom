import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'character_look.dart';

/// How one arm is held, as angles in radians. An arm described by angles
/// keeps its length and never folds the wrong way on its way to a new place.
@immutable
class ArmPose {
  const ArmPose(this.shoulder, this.elbow, {this.towards = 0});

  /// The upper arm: 0 hangs down, a quarter turn points outwards, half a
  /// turn points up.
  final double shoulder;

  /// How much the elbow points at the player, from 0 to 1: the upper arm
  /// then looks shorter.
  final double towards;

  /// The forearm, turned from the upper arm's direction the same way round:
  /// above 0 up on the outside, below 0 inwards across the chest.
  final double elbow;

  static const double upperLength = 35;
  static const double foreLength = 34;

  @override
  bool operator ==(Object other) =>
      other is ArmPose &&
      other.shoulder == shoulder &&
      other.elbow == elbow &&
      other.towards == towards;

  @override
  int get hashCode => Object.hash(shoulder, elbow, towards);
}

/// How the character stands and looks at one moment.
///
/// Lengths are in drawing units: the character is about 240 tall, stands on
/// y = 0, and up is negative.
@immutable
class CharacterPose {
  const CharacterPose({
    this.lift = 0,
    this.squash = 0,
    this.crouch = 0,
    this.sway = 0,
    this.lean = 0,
    this.headTilt = 0,
    this.headTurn = 0.55,
    this.headDrop = 0,
    this.leftArm = restingArm,
    this.rightArm = restingArm,
    this.cupTilt = 0,
    this.sip = 0,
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

  /// The whole figure pressed flat a little, like a button: 0.1 is a tenth
  /// lower and wider. Below 0 it is stretched.
  final double squash;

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

  final ArmPose leftArm;
  final ArmPose rightArm;

  /// How far a cup in the hand is tipped towards the mouth, in radians.
  final double cupTilt;

  /// 1 while the lips are at the cup.
  final double sip;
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

  static const ArmPose restingArm = ArmPose(0.32, -0.4);
  static const ArmPose cheeringArm = ArmPose(2.25, 0.5);

  /// The forearm up, a cup in the hand.
  static const ArmPose holdingArm = ArmPose(0.12, 2.35);

  /// Where the shoulders are, from the hips; the left one mirrored.
  static const Offset shoulderAt = Offset(29, -56);

  Offset get hips => Offset(sway, -76 + crouch);

  /// The elbow and the wrist of the left ([side] -1) or right (1) arm, from
  /// the hips and before the body leans.
  (Offset, Offset) armAt(int side) {
    final arm = side < 0 ? leftArm : rightArm;
    Offset way(double angle) => Offset(side * sin(angle), cos(angle));
    final elbow =
        Offset(shoulderAt.dx * side, shoulderAt.dy) +
        way(arm.shoulder) * (ArmPose.upperLength * (1 - arm.towards));
    return (elbow, elbow + way(arm.shoulder + arm.elbow) * ArmPose.foreLength);
  }

  /// Where the hand on [side] is, from the middle of the floor.
  Offset handAt(int side) {
    final (elbow, wrist) = armAt(side);
    final hand = wrist + (wrist - elbow) / ArmPose.foreLength * 7;
    return hips +
        Offset(
          hand.dx * cos(lean) - hand.dy * sin(lean),
          hand.dx * sin(lean) + hand.dy * cos(lean) - lift,
        );
  }

  /// Standing at ease, a hand resting at each side.
  static const CharacterPose idle = CharacterPose();

  /// Standing at ease with whatever [look] has in hand.
  static CharacterPose idleFor(CharacterLook look) =>
      look.coffee ? _withCoffee : idle;

  /// The elbow a little out, below the shoulder, and the cup tipped at the
  /// lips.
  static const ArmPose sippingArm = ArmPose(1.22, 2.62, towards: 0.34);

  static const CharacterPose _withCoffee = CharacterPose(rightArm: holdingArm);

  /// Both fists up, laughing.
  static const CharacterPose cheer = CharacterPose(
    leftArm: cheeringArm,
    rightArm: cheeringArm,
    leftFoot: Offset(-24, 0),
    rightFoot: Offset(24, 0),
    headTurn: 0.25,
    headTilt: -0.05,
    joy: 1,
    smile: 1,
    mouthOpen: 1,
    browLift: 1,
  );

  @override
  bool operator ==(Object other) =>
      other is CharacterPose &&
      other.lift == lift &&
      other.squash == squash &&
      other.crouch == crouch &&
      other.sway == sway &&
      other.lean == lean &&
      other.headTilt == headTilt &&
      other.headTurn == headTurn &&
      other.headDrop == headDrop &&
      other.leftArm == leftArm &&
      other.rightArm == rightArm &&
      other.cupTilt == cupTilt &&
      other.sip == sip &&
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
    Object.hash(lift, squash),
    crouch,
    sway,
    lean,
    headTilt,
    headTurn,
    headDrop,
    leftArm,
    rightArm,
    Object.hash(cupTilt, sip),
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
