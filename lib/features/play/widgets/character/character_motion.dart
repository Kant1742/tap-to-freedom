import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

import 'character_look.dart';
import 'character_pose.dart';

/// How the character feels, from the state of the game.
enum CharacterMood { fine, unhappy, tired, asleep }

/// What flies off the character.
enum SparkKind { bill, star, dust, cloud, sleep, sweat }

/// One small thing in the air, in the drawing's units from the feet.
class Spark {
  Spark(
    this.kind,
    this.position,
    this.velocity, {
    this.gravity = 0,
    this.life = 1,
    this.spin = 0,
    this.angle = 0,
    this.size = 1,
  });

  final SparkKind kind;
  Offset position;
  Offset velocity;
  final double gravity;

  /// Seconds it lives.
  final double life;
  final double spin;
  final double size;
  double angle;
  double age = 0;

  /// 1 for most of its life, then down to 0.
  double get alpha => ((1 - age / life) / 0.35).clamp(0.0, 1.0);

  bool _advance(double dt) {
    age += dt;
    velocity += Offset(0, gravity * dt);
    position += velocity * dt;
    angle += spin * dt;
    return age < life;
  }
}

/// A value pulled to [target] like by a spring, so movements overshoot a
/// little and several quick taps add up.
class _Spring {
  _Spring(this.value, {required this.speed, this.damping = 0.6})
    : target = value;

  double value;
  double target;
  double velocity = 0;
  double speed;
  double damping;

  void advance(double dt) {
    velocity +=
        (speed * speed * (target - value) - 2 * damping * speed * velocity) *
        dt;
    value += velocity * dt;
  }

  bool get atRest => (value - target).abs() < 0.02 && velocity.abs() < 0.05;
}

enum _Fidget { sip, watch, tie, scratch }

/// Moves the character: breathing, blinking, looking around, small habits,
/// throwing banknotes on every tap and celebrating. Plain logic without
/// widgets: call [advance] every frame and draw [pose] and [sparks].
class CharacterMotion extends ChangeNotifier {
  CharacterMotion({required this.look, Random? random})
    : _random = random ?? Random();

  final Random _random;

  CharacterLook look;
  CharacterMood mood = CharacterMood.fine;

  /// Whether the character also moves when nothing happens. Without it, it
  /// comes to rest after each tap.
  bool idleMotion = true;

  /// How long [cheer] lasts, in seconds.
  static const double cheerSeconds = 2;

  /// Bending the knees before the first jump of [cheer].
  static const double _crouchSeconds = 0.24;

  /// How long and how high the jumps of [cheer] are. The clothes change at
  /// the top of the first one, inside a cloud.
  static const List<(double, double)> _jumps = [
    (0.52, 30),
    (0.42, 20),
    (0.36, 12),
  ];
  static const int _maxBills = 14;

  /// Longer steps than this would make the springs unstable.
  static const double _step = 1 / 120;

  double _time = 0;
  double _rest = 0;
  double? _cheer;
  CharacterLook? _nextLook;
  double _proud = 0;

  /// 0 for a tap now and then, 1 for tapping as fast as possible.
  double _heat = 0;
  double _joy = 0;
  double _eyes = 0.9;
  double _smile = 0.6;
  int _side = -1;

  /// Seconds each hand still stays up for a throw.
  final Map<int, double> _throwing = {-1: 0, 1: 0};

  /// Whether each hand still has to let go of its banknote.
  final Map<int, bool> _holding = {-1: false, 1: false};
  bool _hidden = false;
  bool _changed = false;

  double _nextBlink = 1.5;
  double _blink = 1;
  double _nextGlance = 2;
  _Fidget? _fidget;
  double _fidgetTime = 0;
  double _nextFidget = 2.5;
  double _nextBreath = 0;

  double _lift = 0;
  double _liftSpeed = 0;

  final _crouch = _Spring(0, speed: 26, damping: 0.42);
  final _lean = _Spring(0, speed: 20, damping: 0.4);
  final _tilt = _Spring(0, speed: 17, damping: 0.38);
  final _turn = _Spring(0.55, speed: 9, damping: 0.8);
  final _gazeX = _Spring(0, speed: 24, damping: 1);
  final _gazeY = _Spring(0, speed: 24, damping: 1);
  final _drop = _Spring(0, speed: 8, damping: 0.9);
  final _cup = _Spring(0, speed: 12, damping: 0.9);
  final _towards = _Spring(0, speed: 11, damping: 0.9);
  final _sip = _Spring(0, speed: 16, damping: 1);

  /// Shoulder and elbow angles of each arm.
  late final Map<int, (_Spring, _Spring)> _arms = {
    for (final side in const [-1, 1])
      side: (
        _Spring(_restingArm(side).shoulder, speed: 15, damping: 0.75),
        _Spring(_restingArm(side).elbow, speed: 15, damping: 0.75),
      ),
  };

  final List<Spark> sparks = [];

  bool get isCheering => _cheer != null;

  /// A tap of work: a hand goes up and throws a banknote in the air.
  void tap() {
    _rest = 0;
    _fidget = null;
    _heat = min(1, _heat + 0.13);
    if (isCheering) return;
    // A cup stays in its hand; the other one does the work.
    _side = look.coffee ? -1 : -_side;
    if (_holding[_side]!) _throwBill(_side);
    _throwing[_side] = 0.18;
    _holding[_side] = true;
    // Already up from the tap before: swing back for the next throw.
    final (shoulder, elbow) = _arms[_side]!;
    if (shoulder.value > _releaseAngle) {
      shoulder.velocity = -20;
      elbow.velocity = 12;
    }
    _crouch.velocity += 80 + 40 * _heat;
    _lean.velocity += _side * (0.7 + 0.5 * _heat);
    _tilt.velocity -= _side * 1.2;
    if (_heat > 0.45 && _lift == 0) _liftSpeed = 60 + 55 * _heat;
    notifyListeners();
  }

  /// The upper arm's angle at which the hand lets go.
  static const double _releaseAngle = 1.6;

  /// Lets a banknote fly from where the hand on [side] is now.
  void _throwBill(int side) {
    _holding[side] = false;
    if (sparks.where((s) => s.kind == SparkKind.bill).length >= _maxBills) {
      return;
    }
    sparks.add(
      Spark(
        SparkKind.bill,
        pose.handAt(side) + const Offset(0, -8),
        Offset(
          side * (25 + 95 * _random.nextDouble()),
          -150 - 70 * _random.nextDouble(),
        ),
        gravity: 420,
        life: 0.95,
        spin: side * (2 + 4 * _random.nextDouble()),
        angle: side * 0.4,
      ),
    );
  }

  /// Something was bought: a short proud moment.
  void proud() {
    if (isCheering) return;
    _rest = 0;
    _fidget = null;
    _proud = 0.75;
    _crouch.velocity += 120;
    for (var i = 0; i < 7; i++) {
      final angle = -pi * (0.08 + 0.84 * i / 6);
      final way = Offset(cos(angle), sin(angle));
      sparks.add(
        Spark(
          SparkKind.star,
          // Around the head, never over the face.
          const Offset(0, -186) + way * 72,
          way * (45 + 35 * _random.nextDouble()),
          gravity: 90,
          life: 0.7,
          spin: 3,
          size: 0.8 + 0.6 * _random.nextDouble(),
        ),
      );
    }
    notifyListeners();
  }

  /// A promotion: jumps for joy into [next]'s clothes.
  void cheer(CharacterLook next) {
    // A second promotion in a row starts over from the new clothes.
    look = _nextLook ?? look;
    _nextLook = next;
    _cheer = 0;
    _hidden = false;
    _changed = false;
    _throwing.updateAll((_, _) => 0);
    _holding.updateAll((_, _) => false);
    _rest = 0;
    _fidget = null;
    _lift = 0;
    _liftSpeed = 0;
    notifyListeners();
  }

  /// Puts on [next] without a celebration.
  void dress(CharacterLook next) {
    if (isCheering || identical(next, look)) return;
    look = next;
    notifyListeners();
  }

  void feel(CharacterMood next) {
    if (next == mood) return;
    mood = next;
    _fidget = null;
    _nextBreath = 0.5;
    notifyListeners();
  }

  /// Whether nothing moves until something happens.
  bool get isAtRest =>
      !idleMotion &&
      !isCheering &&
      _proud <= 0 &&
      _lift == 0 &&
      sparks.isEmpty &&
      _joy < 0.01 &&
      _heat == 0 &&
      _throwing.values.every((t) => t <= 0) &&
      [
        _crouch,
        _lean,
        _tilt,
        _drop,
        for (final (shoulder, elbow) in _arms.values) ...[shoulder, elbow],
      ].every((s) => s.atRest);

  /// Whether only breathing and looking around is going on.
  bool get isCalm =>
      !isCheering && _rest > 1 && _lift == 0 && sparks.isEmpty && _joy < 0.05;

  /// Lets [seconds] pass.
  void advance(double seconds) {
    // After a pause of the app there is nothing to catch up with.
    var left = min(seconds, 0.1);
    while (left > 0) {
      final dt = min(left, _step);
      _advance(dt);
      left -= dt;
    }
    notifyListeners();
  }

  ArmPose _restingArm(int side) {
    if (mood == CharacterMood.asleep || mood == CharacterMood.tired) {
      if (!(look.coffee && side > 0)) return const ArmPose(0.2, -0.24);
    }
    final idle = CharacterPose.idleFor(look);
    return side < 0 ? idle.leftArm : idle.rightArm;
  }

  void _advance(double dt) {
    _time += dt;
    _rest += dt;
    _heat = max(0, _heat - dt * 0.55);
    _proud = max(0, _proud - dt);
    sparks.removeWhere((s) => !s._advance(dt));

    _celebrate(dt);
    if (!isCheering) _hop(dt);
    if (idleMotion) _idle(dt);
    _aim(dt);

    final happy = isCheering || _proud > 0;
    final wanted = happy ? 1.0 : (_rest < 0.45 ? 0.35 + 0.5 * _heat : 0.0);
    _joy += (wanted - _joy) * min(1, dt * 14);
    final (eyes, smile) = _face;
    _eyes += (eyes - _eyes) * min(1, dt * 9);
    _smile += (smile - _smile) * min(1, dt * 9);
    for (final s in [
      _crouch,
      _lean,
      _tilt,
      _turn,
      _gazeX,
      _gazeY,
      _drop,
      _cup,
      _sip,
      _towards,
    ]) {
      s.advance(dt);
    }
    for (final MapEntry(key: side, value: (shoulder, elbow)) in _arms.entries) {
      shoulder.advance(dt);
      elbow
        ..advance(dt)
        // No arm unfolds faster, for example from the tie into a throw.
        ..velocity = elbow.velocity.clamp(-26.0, 26.0);
      if (_holding[side]! &&
          (shoulder.value > _releaseAngle && shoulder.velocity > 0 ||
              _throwing[side]! <= 0)) {
        _throwBill(side);
      }
    }
  }

  void _celebrate(double dt) {
    final before = _cheer;
    if (before == null) return;
    final now = before + dt;
    if (now >= cheerSeconds) {
      _changeClothes();
      _cheer = null;
      _lift = 0;
      return;
    }
    _cheer = now;
    _crouch.target = now < _crouchSeconds ? 16 : 0;
    var start = _crouchSeconds;
    for (final (seconds, height) in _jumps) {
      final end = start + seconds;
      if (now >= start && now < end) {
        final part = (now - start) / seconds;
        _lift = height * 4 * part * (1 - part);
        if (part > 0.25) _hide();
        if (part > 0.45) _changeClothes();
        return;
      }
      if (before < end && now >= end) _land();
      start = end;
    }
    _lift = 0;
  }

  void _changeClothes() {
    if (_changed) return;
    _changed = true;
    look = _nextLook ?? look;
    _nextLook = null;
  }

  /// Hides the character in a cloud, just before the clothes change.
  void _hide() {
    if (_hidden) return;
    _hidden = true;
    // Puffs from the hair to the shoes and over both arms, so nobody sees how
    // it is done.
    final now = pose;
    final hips = now.hips - Offset(0, _lift);
    for (final place in [
      for (var row = 0; row < 6; row++)
        for (final x in const [-1, 0, 1])
          Offset(
            x * (row < 4 ? 46.0 : 34.0) + (row.isEven ? 4 : -4),
            -14.0 - 41 * row - _lift,
          ),
      for (final side in const [-1, 1]) ...[
        now.handAt(side),
        hips + now.armAt(side).$1,
      ],
    ]) {
      final way = place - Offset(0, -118 - _lift);
      sparks.add(
        Spark(
          SparkKind.cloud,
          place,
          way * 0.35,
          life: 0.44 + 0.06 * _random.nextDouble(),
          size: 0.8 + 0.35 * _random.nextDouble(),
        ),
      );
    }
  }

  void _land() {
    _lift = 0;
    _crouch.velocity += 200;
    for (final side in const [-1, 1]) {
      sparks.add(
        Spark(
          SparkKind.dust,
          Offset(side * 30.0, -3),
          Offset(side * 60.0, -14),
          life: 0.35,
        ),
      );
    }
  }

  /// Small jumps while tapping fast.
  void _hop(double dt) {
    if (_lift <= 0 && _liftSpeed <= 0) return;
    _lift += _liftSpeed * dt;
    _liftSpeed -= 900 * dt;
    if (_lift <= 0) {
      _lift = 0;
      _liftSpeed = 0;
    }
  }

  void _idle(double dt) {
    final asleep = mood == CharacterMood.asleep;
    _blink += dt;
    _nextBlink -= dt;
    if (_nextBlink <= 0) {
      _blink = 0;
      // Now and then twice in a row.
      _nextBlink = _random.nextInt(5) == 0
          ? 0.28
          : 1.8 + 3 * _random.nextDouble();
    }
    _nextGlance -= dt;
    if (_nextGlance <= 0) {
      _nextGlance = 1.4 + 3 * _random.nextDouble();
      final (turn, x, y) = const [
        (0.55, 0.0, 0.0),
        (0.2, 0.0, 0.0),
        (0.75, 0.8, -0.1),
        (-0.45, -0.7, 0.0),
        (0.5, 0.2, -0.7),
      ][_random.nextInt(5)];
      _turn.target = turn;
      _gazeX.target = x;
      _gazeY.target = y;
    }
    if (_rest < 0.6 && !asleep) {
      // Working: eyes on the player.
      _turn.target = 0.35;
      _gazeX.target = 0;
      _gazeY.target = 0;
    }

    _nextBreath -= dt;
    if (_nextBreath <= 0) {
      if (asleep) {
        _nextBreath = 1.1;
        sparks.add(
          Spark(
            SparkKind.sleep,
            const Offset(60, -212),
            const Offset(11, -20),
            life: 2.6,
            angle: -0.15,
          ),
        );
      } else if (mood == CharacterMood.tired) {
        _nextBreath = 1.6;
        sparks.add(
          Spark(
            SparkKind.sweat,
            const Offset(-37, -190),
            const Offset(-10, 6),
            gravity: 70,
            life: 0.8,
          ),
        );
      }
    }

    if (mood != CharacterMood.fine) return;
    if (_fidget != null) {
      _fidgetTime += dt;
      if (_fidgetTime > _fidgetSeconds) {
        _fidget = null;
        _nextFidget = 6 + 6 * _random.nextDouble();
      }
    } else if (_rest > 2.5) {
      _nextFidget -= dt;
      if (_nextFidget <= 0) {
        _fidgetTime = 0;
        final habits = [
          if (look.coffee) ...[_Fidget.sip, _Fidget.sip],
          if (look.watch != null) _Fidget.watch,
          if (look.tie != null && !look.coffee) _Fidget.tie,
          if (look.tie == null) _Fidget.scratch,
        ];
        _fidget = habits[_random.nextInt(habits.length)];
      }
    }
  }

  static const double _fidgetSeconds = 2.4;

  /// How long the cup is up in a sip.
  static const double _sipSeconds = 1.7;

  /// Sets where everything should be right now.
  void _aim(double dt) {
    final tired = mood == CharacterMood.tired;
    final asleep = mood == CharacterMood.asleep;
    _lean.target = tired ? 0.05 : 0;
    _tilt.target = asleep ? 0.26 : (tired ? 0.1 : 0);
    _drop.target = asleep ? 7 : (tired ? 6 : 0);
    if (!isCheering) _crouch.target = asleep ? 3 : (tired ? 2.5 : 0);

    _cup.target = 0;
    _sip.target = 0;
    _towards.target = 0;
    for (final side in const [-1, 1]) {
      final (shoulder, elbow) = _arms[side]!;
      var arm = _restingArm(side);
      var speed = 15.0;
      var damping = 0.75;
      final throwing = _throwing[side]!;
      final cheering = _cheer;
      if (cheering != null && cheering < _crouchSeconds) {
        // Swinging back before the jump.
        if (!(look.coffee && side > 0)) arm = const ArmPose(0.45, -0.3);
        speed = 20;
        damping = 0.95;
      } else if (cheering != null ||
          _proud > 0 && side == (look.coffee ? -1 : 1)) {
        final wave = 0.1 * sin(_time * 20 + side);
        arm = ArmPose(
          CharacterPose.cheeringArm.shoulder + wave,
          CharacterPose.cheeringArm.elbow,
        );
        speed = 22;
      } else if (throwing > 0) {
        arm = tired ? const ArmPose(1.7, 0.95) : ArmPose(2 + 0.15 * _heat, 0.9);
        speed = 26;
        damping = 0.8;
        _throwing[side] = throwing - dt;
      } else {
        final habit = _habitArm(side);
        if (habit != null) {
          arm = habit;
          speed = 11;
          damping = 0.9;
        } else if (_heat > 0.25 && !tired && !(look.coffee && side > 0)) {
          // Fists up, ready for the next throw.
          arm = const ArmPose(0.95, 1.6);
          speed = 22;
        }
      }
      shoulder
        ..target = arm.shoulder
        ..speed = speed
        ..damping = damping;
      elbow
        ..target = arm.elbow
        ..speed = speed
        ..damping = damping;
    }
    switch (_fidget) {
      case _Fidget.sip:
        _turn.target = 0.35;
        _gazeX.target = 0;
        _gazeY.target = 0;
        if (_fidgetTime < _sipSeconds) {
          _towards.target = CharacterPose.sippingArm.towards;
          _cup.target = 1.1;
          if (_fidgetTime > 0.35) {
            _sip.target = 1;
            // The head goes back a little further with each of two gulps.
            final gulp = sin((_fidgetTime - 0.35) * 9);
            _cup.target = 1.15 + 0.07 * gulp;
            _tilt.target = -0.05 - 0.03 * gulp;
            _drop.target = -1.5 - 1.5 * gulp;
          }
        } else {
          // Good coffee.
          _joy = max(_joy, 0.3);
        }
      case _Fidget.watch:
        _turn.target = -0.3;
        _gazeX.target = -0.3;
        _gazeY.target = 1;
        _tilt.target = -0.05;
      case _Fidget.tie:
        _drop.target = -2;
        _turn.target = 0.1;
      case _Fidget.scratch:
        _gazeX.target = -0.4;
        _gazeY.target = -0.9;
        _tilt.target = 0.07;
      case null:
    }
  }

  /// How a habit holds the arm, or null when it is over or not needed.
  ArmPose? _habitArm(int side) {
    if (_fidgetTime > _fidgetSeconds - 0.4) return null;
    return switch (_fidget) {
      _Fidget.sip when side > 0 =>
        _fidgetTime < _sipSeconds ? CharacterPose.sippingArm : null,
      _Fidget.watch when side < 0 => const ArmPose(0.55, -2.4),
      _Fidget.tie when side > 0 => ArmPose(0.3, -2.7 + 0.07 * sin(_time * 14)),
      _Fidget.scratch when side > 0 => ArmPose(
        2.2,
        1.25 + 0.1 * sin(_time * 24),
      ),
      _ => null,
    };
  }

  /// How far the eyes are open and how much it smiles in each mood.
  (double, double) get _face => switch (mood) {
    CharacterMood.fine => (0.9, 0.6),
    CharacterMood.unhappy => (0.82, -0.6),
    CharacterMood.tired => (0.5, -0.45),
    CharacterMood.asleep => (0, 0.1),
  };

  /// The arm on [side] as it is drawn. Halfway up or down the elbow bends
  /// more, so the hand passes close to the body instead of the straight arm
  /// swinging out like a signpost.
  ArmPose _armNow(int side, double breath) {
    final (shoulder, elbow) = _arms[side]!;
    final up = shoulder.value;
    final bent = elbow.value;
    final halfway = up <= 0.32 || up >= 2.0
        ? 0.0
        : sin((up - 0.32) / 1.68 * pi);
    // Not for arms that are bent on purpose, like the one with the cup.
    final loose =
        ((bent + 1.2) / 0.9).clamp(0.0, 1.0) *
        ((2.2 - bent) / 0.8).clamp(0.0, 1.0);
    return ArmPose(
      up + breath * 0.015,
      bent + 1.25 * halfway * loose,
      towards: side > 0 ? _towards.value.clamp(0.0, 1.0) : 0,
    );
  }

  /// How the character stands at this moment.
  CharacterPose get pose {
    final asleep = mood == CharacterMood.asleep;
    final low = asleep || mood == CharacterMood.tired;
    final breath = idleMotion ? sin(_time * (low ? 1.5 : 2.3)) : 0.0;
    final sway = idleMotion ? sin(_time * 0.7) : 0.0;
    final lids = _blink < 0.15 ? (_blink / 0.075 - 1).abs() : 1.0;
    final joy = asleep ? 0.0 : _joy;
    final celebrating = isCheering || _proud > 0;
    return CharacterPose(
      lift: _lift,
      crouch: max(-3, _crouch.value + breath * (low ? 1.2 : 0.7)),
      sway: sway * 1.6,
      lean: _lean.value + sway * 0.008,
      headTilt: _tilt.value + sin(_time * 1.15) * (idleMotion ? 0.018 : 0),
      headTurn: _turn.value.clamp(-1, 1),
      headDrop: _drop.value + breath * (low ? 1.6 : 0.9),
      leftArm: _armNow(-1, breath),
      rightArm: _armNow(1, breath),
      cupTilt: _cup.value,
      sip: _sip.value,
      leftFoot: Offset(-19, _lift > 8 ? min(6, (_lift - 8) * 0.3) : 0),
      rightFoot: Offset(19, _lift > 8 ? min(3, (_lift - 8) * 0.15) : 0),
      eyesOpen: (_eyes + 0.1 * joy) * lids * (1 - _sip.value).clamp(0.0, 1.0),
      joy: celebrating ? joy : 0,
      smile: _smile + (1 - _smile) * joy,
      mouthOpen: low ? 0.35 * joy : joy,
      browLift: 0.8 * joy,
      gaze: Offset(_gazeX.value, _gazeY.value),
    );
  }
}
