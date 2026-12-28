import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

import 'character_look.dart';
import 'character_pose.dart';

/// How the character feels, from the state of the game.
enum CharacterMood { fine, unhappy, tired, asleep }

/// What flies off the character.
enum SparkKind { bill, star, dust, sleep, sweat }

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

  /// The character has turned to its new clothes at this moment.
  static const double _changeAt = 0.3;
  static const double _spinSeconds = 0.6;
  static const double _jumpSeconds = 0.46;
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
  final Map<int, double> _throwing = {-1: 0, 1: 0};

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
  late final Map<int, (_Spring, _Spring)> _hands = {
    for (final side in const [-1, 1])
      side: (
        _Spring(_restingHand(side).dx, speed: 22, damping: 0.55),
        _Spring(_restingHand(side).dy, speed: 22, damping: 0.55),
      ),
  };

  final List<Spark> sparks = [];

  bool get isCheering => _cheer != null;

  /// How wide the character is drawn, for turning around on the spot.
  double get spin {
    final t = _cheer;
    if (t == null || t >= _spinSeconds) return 1;
    final turned = Curves.easeInOut.transform(t / _spinSeconds);
    return max(cos(turned * 2 * pi).abs(), 0.06);
  }

  /// A tap of work: one hand throws a banknote in the air.
  void tap() {
    _rest = 0;
    _fidget = null;
    _heat = min(1, _heat + 0.13);
    if (isCheering) return;
    _side = -_side;
    _throwing[_side] = 0.1;
    _crouch.velocity += 95 + 45 * _heat;
    _lean.velocity += _side * (0.9 + 0.7 * _heat);
    _tilt.velocity -= _side * 1.5;
    if (_heat > 0.45 && _lift == 0) _liftSpeed = 60 + 55 * _heat;
    if (sparks.where((s) => s.kind == SparkKind.bill).length < _maxBills) {
      sparks.add(
        Spark(
          SparkKind.bill,
          Offset(_side * 48.0, mood == CharacterMood.tired ? -140 : -176),
          Offset(
            _side * (25 + 70 * _random.nextDouble()),
            -150 - 90 * _random.nextDouble(),
          ),
          gravity: 430,
          life: 0.95,
          spin: _side * (2 + 5 * _random.nextDouble()),
          angle: _random.nextDouble() * pi,
        ),
      );
    }
    notifyListeners();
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
          const Offset(0, -150) + way * 55,
          way * (70 + 50 * _random.nextDouble()),
          gravity: 90,
          life: 0.7,
          spin: 3,
          size: 0.8 + 0.6 * _random.nextDouble(),
        ),
      );
    }
    notifyListeners();
  }

  /// A promotion: turns around into [next]'s clothes and jumps for joy.
  void cheer(CharacterLook next) {
    // A second promotion in a row starts over from the new clothes.
    look = _nextLook ?? look;
    _nextLook = next;
    _cheer = 0;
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
        for (final (x, y) in _hands.values) ...[x, y],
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

  Offset _restingHand(int side) {
    final idle = CharacterPose.idleFor(look);
    return side < 0 ? idle.leftHand : idle.rightHand;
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
    for (final s in [_crouch, _lean, _tilt, _turn, _gazeX, _gazeY, _drop]) {
      s.advance(dt);
    }
    for (final (x, y) in _hands.values) {
      x.advance(dt);
      y.advance(dt);
    }
  }

  void _celebrate(double dt) {
    final before = _cheer;
    if (before == null) return;
    final now = before + dt;
    if (before < _changeAt && now >= _changeAt) {
      look = _nextLook ?? look;
      _nextLook = null;
    }
    if (now >= cheerSeconds) {
      _cheer = null;
      _lift = 0;
      return;
    }
    _cheer = now;
    // Three jumps after the turn, each a little lower.
    final jumping = now - _spinSeconds;
    if (jumping < 0) {
      _crouch.target = now > _spinSeconds - 0.16 ? 15 : 0;
      return;
    }
    _crouch.target = 0;
    final jump = jumping ~/ _jumpSeconds;
    final part = (jumping % _jumpSeconds) / _jumpSeconds;
    final wasUp = _lift > 0;
    _lift = jump < 3 ? (44 - 10 * jump) * 4 * part * (1 - part) : 0;
    final landed = (jumping - dt) ~/ _jumpSeconds != jump && wasUp;
    if (landed) {
      _crouch.velocity += 260;
      for (final side in const [-1, 1]) {
        sparks.add(
          Spark(
            SparkKind.dust,
            Offset(side * 30.0, -3),
            Offset(side * 60.0, -14),
            life: 0.4,
          ),
        );
      }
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
            const Offset(34, -205),
            const Offset(13, -24),
            life: 2.6,
            angle: -0.15,
          ),
        );
      } else if (mood == CharacterMood.tired) {
        _nextBreath = 1.6;
        sparks.add(
          Spark(
            SparkKind.sweat,
            const Offset(-41, -196),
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

  static const double _fidgetSeconds = 1.9;

  /// Sets where everything should be right now.
  void _aim(double dt) {
    final tired = mood == CharacterMood.tired;
    final asleep = mood == CharacterMood.asleep;
    _lean.target = tired ? 0.05 : 0;
    _tilt.target = asleep ? 0.26 : (tired ? 0.1 : 0);
    _drop.target = asleep ? 7 : (tired ? 6 : 0);
    if (!isCheering) _crouch.target = asleep ? 3 : (tired ? 2.5 : 0);

    for (final side in const [-1, 1]) {
      final (x, y) = _hands[side]!;
      var at = _restingHand(side);
      var speed = 19.0;
      var damping = 0.58;
      final throwing = _throwing[side]!;
      if (isCheering && _cheer! < _spinSeconds) {
        // Arms close to the body for the turn.
        at = Offset(side * 30.0, -34);
        speed = 24;
      } else if (isCheering || _proud > 0 && side > 0) {
        at = side < 0
            ? CharacterPose.cheer.leftHand
            : CharacterPose.cheer.rightHand;
        at += Offset(0, 5 * sin(_time * 22 + side));
        speed = 30;
      } else if (throwing > 0) {
        at = Offset(side * 54.0, tired ? -74 : -104 - 12 * _heat);
        speed = 46;
        damping = 0.75;
        _throwing[side] = throwing - dt;
      } else {
        final habit = _habitHand(side);
        if (habit != null) {
          at = habit;
          speed = 13;
          damping = 0.85;
        } else if (_heat > 0.3) {
          // Ready for the next throw.
          at = Offset(side * 50.0, -30);
        }
      }
      x
        ..target = at.dx
        ..speed = speed
        ..damping = damping;
      y
        ..target = at.dy
        ..speed = speed
        ..damping = damping;
    }
    switch (_fidget) {
      case _Fidget.sip:
        if (_fidgetTime < _fidgetSeconds - 0.4) _tilt.target = -0.09;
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

  /// Where a habit wants the hand, or null when it is over or not needed.
  Offset? _habitHand(int side) {
    if (_fidgetTime > _fidgetSeconds - 0.4) return null;
    return switch (_fidget) {
      _Fidget.sip when side > 0 => const Offset(24, -60),
      _Fidget.watch when side < 0 => const Offset(-10, -38),
      _Fidget.tie when side > 0 => Offset(9, -50 + 2.5 * sin(_time * 14)),
      _Fidget.scratch when side > 0 => Offset(46, -112 + 3.5 * sin(_time * 24)),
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

  /// How the character stands at this moment.
  CharacterPose get pose {
    final asleep = mood == CharacterMood.asleep;
    final low = asleep || mood == CharacterMood.tired;
    final breath = idleMotion ? sin(_time * (low ? 1.5 : 2.3)) : 0.0;
    final sway = idleMotion ? sin(_time * 0.7) : 0.0;
    final lids = _blink < 0.15 ? (_blink / 0.075 - 1).abs() : 1.0;
    final joy = asleep ? 0.0 : _joy;
    final celebrating = isCheering || _proud > 0;
    final (lx, ly) = _hands[-1]!;
    final (rx, ry) = _hands[1]!;
    final breathing = Offset(0, breath * (low ? 1.8 : 1.1));
    return CharacterPose(
      lift: _lift,
      crouch: max(-3, _crouch.value + breath * (low ? 1.2 : 0.7)),
      sway: sway * 1.6,
      lean: _lean.value + sway * 0.008,
      headTilt: _tilt.value + sin(_time * 1.15) * (idleMotion ? 0.018 : 0),
      headTurn: _turn.value.clamp(-1, 1),
      headDrop: _drop.value + breath * (low ? 1.6 : 0.9),
      leftHand: Offset(lx.value, ly.value) + breathing,
      rightHand: Offset(rx.value, ry.value) + breathing,
      leftFoot: Offset(-19, _lift > 8 ? min(6, (_lift - 8) * 0.3) : 0),
      rightFoot: Offset(19, _lift > 8 ? min(3, (_lift - 8) * 0.15) : 0),
      eyesOpen: (_eyes + 0.1 * joy) * lids,
      joy: celebrating ? joy : 0,
      smile: _smile + (1 - _smile) * joy,
      mouthOpen: low ? 0.35 * joy : joy,
      browLift: 0.8 * joy,
      gaze: Offset(_gazeX.value, _gazeY.value),
    );
  }
}
