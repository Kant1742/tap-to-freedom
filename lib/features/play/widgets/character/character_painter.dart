import 'dart:math';

import 'package:flutter/rendering.dart';

import 'character_look.dart';
import 'character_pose.dart';

/// Draws the character in [look], standing as [pose] says. Every part has a
/// dark outline and a light side (top left) and a shaded side.
///
/// The size's height is the character's height. Raised arms and jumps are
/// drawn outside of it.
class CharacterPainter extends CustomPainter {
  CharacterPainter({required this.look, required this.pose});

  final CharacterLook look;
  final CharacterPose pose;

  /// The drawing's units in the height of the box.
  static const double unitsTall = 246;

  static const _outline = Color(0xFF2B1B2C);
  static const _skin = Color(0xFFFFC79C);
  static const _skinShade = Color(0xFFE99B72);
  static const _white = Color(0xFFFFFFFF);
  static const _brown = Color(0xFF5B3426);
  static const _brownLight = Color(0xFF8A5238);
  static const _brownDark = Color(0xFF3F2220);
  static const _silver = Color(0xFFC9CEDA);
  static const _silverLight = Color(0xFFF4F6FA);
  static const _silverDark = Color(0xFF949BAE);

  /// Half of the outline's width, around every part.
  static const double _line = 1.7;

  static const double _thigh = 33.5;
  static const double _shin = 32.5;

  static Paint _fill(Color c) => Paint()..color = c;
  static Paint _stroke(Color c, double width) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  static final Paint _ink = _stroke(_outline, 2 * _line);

  static Color _dark(Color c, [double by = 0.24]) =>
      Color.lerp(c, const Color(0xFF241345), by)!;
  static Color _light(Color c, [double by = 0.22]) =>
      Color.lerp(c, _white, by)!;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.height / unitsTall;
    canvas
      ..save()
      ..translate(size.width / 2, size.height - 4 * unit)
      ..scale(unit);
    _shadow(canvas);
    canvas.translate(0, -pose.lift);

    final hips = pose.hips;
    if (look.backpack) {
      _inBody(canvas, hips, () => _backpack(canvas));
    }
    _leg(canvas, hips + const Offset(-11, 0), pose.leftFoot, -1);
    _leg(canvas, hips + const Offset(11, 0), pose.rightFoot, 1);
    _inBody(canvas, hips, () {
      _neck(canvas);
      _torso(canvas);
      _head(canvas);
      _arm(canvas, -1);
      _arm(canvas, 1);
    });
    canvas.restore();
  }

  void _inBody(Canvas canvas, Offset hips, VoidCallback draw) {
    canvas
      ..save()
      ..translate(hips.dx, hips.dy)
      ..rotate(pose.lean);
    draw();
    canvas.restore();
  }

  /// The shadow shrinks as the character leaves the floor.
  void _shadow(Canvas canvas) {
    final near = (1 - pose.lift / 120).clamp(0.35, 1.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(pose.sway * 0.4, 1),
        width: 96 * near,
        height: 13 * near,
      ),
      _fill(const Color(0xFF1B1030).withValues(alpha: 0.24 * near)),
    );
  }

  // --- limbs ---------------------------------------------------------------

  /// Where the knee is, between [from] and [to]. [side] says which way it
  /// bends, from -1 to 1. A target out of reach gives a straight limb.
  static (Offset, Offset) _bend(
    Offset from,
    Offset to,
    double upper,
    double lower,
    double side,
  ) {
    var d = to - from;
    final reach = upper + lower - 0.5;
    if (d.distance > reach) d = d / d.distance * reach;
    final length = max(d.distance, 1.0);
    final along =
        (upper * upper - lower * lower + length * length) / (2 * length);
    final out = sqrt(max(0, upper * upper - along * along)) * side;
    final dir = d / length;
    return (from + dir * along + Offset(-dir.dy, dir.dx) * out, from + d);
  }

  /// The outline of one bent limb, [grow] wider than its [radii].
  static Path _limbShape(
    Offset a,
    Offset joint,
    Offset b,
    (double, double, double) radii,
    double grow,
  ) {
    final (ra, rj, rb) = radii;
    final path = Path();
    void segment(Offset from, Offset to, double r1, double r2) {
      final d = to - from;
      if (d.distance < 0.1) return;
      final n = Offset(-d.dy, d.dx) / d.distance;
      // The same way round as the circles, so they add up to one shape.
      path.addPolygon([
        from - n * r1,
        to - n * r2,
        to + n * r2,
        from + n * r1,
      ], true);
    }

    segment(a, joint, ra + grow, rj + grow);
    segment(joint, b, rj + grow, rb + grow);
    for (final (at, r) in [(a, ra), (joint, rj), (b, rb)]) {
      path.addOval(Rect.fromCircle(center: at, radius: r + grow));
    }
    return path;
  }

  /// How far the lit side of a limb is moved towards the light.
  static const Offset _toLight = Offset(-3.4, -1.2);

  /// How much smaller than its radii a limb is inside its outline.
  static const double _inside = 0.85;

  /// One bent limb: outline, shaded side and lit side. [outlined] are the
  /// places that have an outline, if not everywhere.
  ///
  /// Runs for every limb in every frame, so it only clips: combining paths
  /// made drawing the character four times slower.
  static void _limb(
    Canvas canvas,
    Offset a,
    Offset joint,
    Offset b,
    (double, double, double) radii,
    Color color, {
    List<Path>? outlined,
  }) {
    final outline = _limbShape(a, joint, b, radii, _line);
    if (outlined == null) {
      canvas.drawPath(outline, _fill(_outline));
    } else {
      for (final place in outlined) {
        canvas
          ..save()
          ..clipPath(place)
          ..drawPath(outline, _fill(_outline))
          ..restore();
      }
    }
    final shape = _limbShape(a, joint, b, radii, -_inside);
    canvas
      ..drawPath(shape, _fill(_dark(color)))
      ..save()
      ..clipPath(shape)
      ..drawPath(shape.shift(_toLight), _fill(color))
      ..restore();
  }

  void _leg(Canvas canvas, Offset hip, Offset foot, double side) {
    final ankle = foot + const Offset(0, -11);
    final (knee, end) = _bend(
      hip,
      ankle,
      _thigh,
      _shin,
      // Knees bend mostly towards the player, only a little outwards.
      -side * 0.4,
    );
    _shoe(canvas, end + const Offset(0, 11), side);
    _limb(canvas, hip, knee, end, (14.5, 11.5, 10), look.trousers);
    if (look.sneakers) {
      // Turned-up trouser legs.
      final cuff = RRect.fromRectAndRadius(
        Rect.fromCenter(center: end + const Offset(0, 2), width: 22, height: 8),
        const Radius.circular(3),
      );
      canvas
        ..drawRRect(cuff, _ink)
        ..drawRRect(cuff, _fill(_light(look.trousers, 0.4)));
    }
  }

  void _shoe(Canvas canvas, Offset foot, double side) {
    canvas
      ..save()
      ..translate(foot.dx, foot.dy)
      ..scale(side, 1);
    final upper = Path()
      ..moveTo(-10, -4)
      ..lineTo(-10, -14)
      ..lineTo(8, -14)
      ..cubicTo(10, -9, 21, -10, 22, -3)
      ..close();
    final sole = RRect.fromLTRBR(-12, -5, 23.5, 0.5, const Radius.circular(3));
    canvas
      ..drawPath(upper, _ink)
      ..drawRRect(sole, _ink)
      ..drawPath(upper, _fill(look.shoes))
      ..drawRRect(sole, _fill(look.sneakers ? _white : _dark(look.shoes, 0.5)));
    if (look.sneakers) {
      final lace = _stroke(_dark(look.shoes, 0.35), 1.6);
      canvas
        ..drawLine(const Offset(5, -11), const Offset(9, -13.5), lace)
        ..drawLine(const Offset(9, -8.5), const Offset(12.5, -11), lace);
    } else {
      canvas.drawLine(
        const Offset(8, -10),
        const Offset(15, -7.5),
        _stroke(_light(look.shoes, 0.4), 1.8),
      );
    }
    canvas.restore();
  }

  void _arm(Canvas canvas, int side) {
    final from = Offset(
      CharacterPose.shoulderAt.dx * side,
      CharacterPose.shoulderAt.dy,
    );
    final (elbow, wrist) = pose.armAt(side);
    final sleeve = look.jacket ?? look.top;
    final shoulder = _Shoulder(
      side: side,
      from: from,
      elbow: elbow,
      body: _body,
      angle: (side < 0 ? pose.leftArm : pose.rightArm).shoulder,
    );
    const radius = _Shoulder.radius;

    final along = (wrist - elbow) / max((wrist - elbow).distance, 1);
    final end = elbow + (wrist - elbow) * 0.86;
    if (look.rolledSleeves) {
      _limb(canvas, from, elbow, wrist, (8, 7, 5.8), _skin);
      final cuff = elbow + (wrist - elbow) * 0.12;
      _limb(
        canvas,
        from,
        elbow,
        cuff,
        (radius, 9.6, 9),
        sleeve,
        outlined: shoulder.outlined,
      );
      final across = Offset(-along.dy, along.dx) * 8;
      canvas.drawLine(
        cuff - across,
        cuff + across,
        _stroke(_light(sleeve, 0.35), 3.4),
      );
    } else {
      _limb(
        canvas,
        from,
        elbow,
        end,
        (radius, 9.6, 8),
        sleeve,
        outlined: shoulder.outlined,
      );
      if (look.jacket != null) {
        // A strip of the shirt's cuff.
        final across = Offset(-along.dy, along.dx) * 6.4;
        final at = end + along * 7;
        canvas
          ..drawLine(at - across, at + across, _stroke(_outline, 7))
          ..drawLine(at - across, at + across, _stroke(look.top, 3.8));
      }
    }
    _joinShoulder(
      canvas,
      shoulder,
      _limbShape(from, elbow, elbow, (radius, 9.6, 9.6), 0),
      sleeve,
    );
    final watch = look.watch;
    if (watch != null && side < 0) {
      final at = end + along * 5;
      final across = Offset(-along.dy, along.dx) * 7.4;
      canvas
        ..drawLine(at - across, at + across, _stroke(_outline, 7.4))
        ..drawLine(at - across, at + across, _stroke(watch, 4.2))
        ..drawCircle(at, 5.6, _fill(_outline))
        ..drawCircle(at, 4.2, _fill(watch))
        ..drawCircle(at, 2.7, _fill(_white));
    }
    final holding = look.coffee && side > 0;
    if (holding) _coffee(canvas, wrist);
    _hand(canvas, wrist + along * 5, along, side * 1.0, gripping: holding);
  }

  /// Lets the sleeve grow out of the body as one piece of cloth.
  void _joinShoulder(
    Canvas canvas,
    _Shoulder shoulder,
    Path arm,
    Color sleeve,
  ) {
    final round = Path()
      ..addOval(
        Rect.fromCircle(center: shoulder.from, radius: _Shoulder.radius + 0.6),
      );
    canvas
      ..save()
      ..clipPath(_body)
      // The arm's shaded side runs out before it reaches the chest.
      ..save()
      ..clipPath(arm)
      ..drawPath(shoulder.lit, _fill(sleeve))
      ..restore()
      // The round end of the sleeve leaves a hairline in the chest.
      ..save()
      ..clipRect(
        Rect.fromLTRB(
          shoulder.side < 0 ? shoulder.from.dx : shoulder.from.dx - 20,
          shoulder.from.dy - 20,
          shoulder.side < 0 ? shoulder.from.dx + 20 : shoulder.from.dx,
          shoulder.from.dy + 20,
        ),
      )
      ..clipPath(shoulder.end)
      ..drawCircle(
        shoulder.from,
        _Shoulder.radius - _inside,
        _stroke(sleeve, 1.2),
      )
      ..restore()
      // The fold under the arm ends in a point.
      ..drawPath(shoulder.crease, _fill(_outline))
      // What lies over the shoulder.
      ..clipPath(round, doAntiAlias: false);
    if (look.jacket != null) _lapel(canvas, look.jacket!, shoulder.side * 1.0);
    if (look.backpack) _strap(canvas, shoulder.side * 1.0);
    canvas.restore();
  }

  /// A loose fist with a thumb; [along] is the way the forearm points.
  void _hand(
    Canvas canvas,
    Offset at,
    Offset along,
    double side, {
    bool gripping = false,
  }) {
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(gripping ? -pose.cupTilt : atan2(along.dy, along.dx) - pi / 2)
      ..scale(-side, 1);
    final palm = RRect.fromLTRBAndCorners(
      -8.6,
      -8,
      8.6,
      10,
      topLeft: const Radius.circular(6),
      topRight: const Radius.circular(6),
      bottomLeft: const Radius.circular(8),
      bottomRight: const Radius.circular(8),
    );
    final thumb = RRect.fromLTRBR(3.4, -6, 10.6, 5.5, const Radius.circular(4));
    canvas
      ..drawRRect(palm, _ink)
      ..drawRRect(palm, _fill(_skin));
    final crease = _stroke(_skinShade, 1.6);
    for (final x in [-4.2, 0.4]) {
      canvas.drawLine(Offset(x, 4), Offset(x, 8), crease);
    }
    canvas
      ..drawRRect(thumb, _stroke(_skinShade, 2.4))
      ..drawRRect(thumb, _fill(_skin))
      ..restore();
  }

  void _coffee(Canvas canvas, Offset hand) {
    canvas
      ..save()
      ..translate(hand.dx, hand.dy)
      ..rotate(-pose.cupTilt)
      ..translate(0, -6);
    final cup = Path()
      ..addPolygon(const [
        Offset(-9, -16),
        Offset(9, -16),
        Offset(6.5, 16),
        Offset(-6.5, 16),
      ], true);
    final lid = RRect.fromLTRBR(-11, -21, 11, -14, const Radius.circular(3));
    final sleeve = Path()
      ..addPolygon(const [
        Offset(-8.3, -7),
        Offset(8.3, -7),
        Offset(7.2, 6),
        Offset(-7.2, 6),
      ], true);
    canvas
      ..drawPath(cup, _ink)
      ..drawRRect(lid, _ink)
      ..drawPath(cup, _fill(const Color(0xFFFFF7ED)))
      ..drawPath(sleeve, _fill(const Color(0xFF16A34A)))
      ..drawRRect(lid, _fill(const Color(0xFF6B4226)))
      ..restore();
  }

  // --- body ----------------------------------------------------------------

  void _backpack(Canvas canvas) {
    final pack = RRect.fromLTRBR(-38, -62, 38, -6, const Radius.circular(16));
    canvas
      ..drawRRect(pack, _ink)
      ..drawRRect(pack, _fill(const Color(0xFFF59E0B)));
  }

  void _neck(Canvas canvas) {
    canvas
      ..drawRRect(
        RRect.fromLTRBR(-10, -86, 10, -58, const Radius.circular(4)),
        _ink,
      )
      ..drawRect(const Rect.fromLTRB(-10, -86, 10, -56), _fill(_skinShade));
  }

  /// The top corners are exactly as round as the sleeves, so a shoulder and
  /// the arm in it are one line.
  static final Path _body = () {
    const from = CharacterPose.shoulderAt;
    const r = _Shoulder.radius - _inside;
    // Where the line from the collar touches the round shoulder.
    const collar = Offset(13, -69);
    final away = collar - from;
    final touch = away.direction + acos(r / away.distance);
    Rect corner(double side) =>
        Rect.fromCircle(center: Offset(from.dx * side, from.dy), radius: r);
    return Path()
      ..moveTo(collar.dx, collar.dy)
      ..arcTo(corner(1), touch, -touch, false)
      ..cubicTo(37, -34, 29, -14, 28, 8)
      ..quadraticBezierTo(0, 13, -28, 8)
      ..cubicTo(-29, -14, -37, -34, -from.dx - r, from.dy)
      ..arcTo(corner(-1), pi, -touch, false)
      ..lineTo(-collar.dx, collar.dy)
      ..quadraticBezierTo(0, -62, collar.dx, collar.dy)
      ..close();
  }();
  static final Paint _bodyInk = _stroke(_outline, 2 * (_line + _inside));

  static Path _polygon(List<Offset> points) => Path()..addPolygon(points, true);

  void _torso(Canvas canvas) {
    final outer = look.jacket ?? look.top;
    if (look.hoodie) {
      final hood = Path()
        ..moveTo(-27, -62)
        ..cubicTo(-30, -84, -12, -80, 0, -80)
        ..cubicTo(12, -80, 30, -84, 27, -62)
        ..close();
      canvas
        ..drawPath(hood, _ink)
        ..drawPath(hood, _fill(_dark(look.top, 0.38)))
        // The neck again, now in front of the hood.
        ..drawRect(const Rect.fromLTRB(-9, -84, 9, -58), _fill(_skinShade));
    }
    canvas
      ..drawPath(_body, _bodyInk)
      ..save()
      ..clipPath(_body)
      ..drawPath(_body, _fill(outer))
      // The side away from the light.
      ..drawPath(
        Path()
          ..moveTo(40, -46)
          ..lineTo(36, -43.5)
          ..cubicTo(24, -37, 15, -18, 15, 16)
          ..lineTo(40, 16)
          ..close(),
        _fill(_dark(outer)),
      );
    if (look.hoodie) {
      _hoodie(canvas);
    } else if (look.jacket != null) {
      _suit(canvas, look.jacket!);
    } else {
      _shirt(canvas);
    }
    canvas.restore();
    if (look.jacket == null && !look.hoodie) _collar(canvas);
    if (look.backpack) {
      _strap(canvas, -1);
      _strap(canvas, 1);
    }
    if (look.lanyard) {
      final cord = _stroke(const Color(0xFFF43F5E), 2.6);
      canvas.drawPath(
        Path()
          ..moveTo(-11, -66)
          ..lineTo(0, -34)
          ..lineTo(11, -66),
        cord,
      );
      _badge(canvas, const Offset(0, -25), const Color(0xFFF43F5E));
    }
    if (look.badge) {
      _badge(canvas, const Offset(16, -34), const Color(0xFF2563EB));
    }
  }

  void _strap(Canvas canvas, double side) {
    final strap = Path()
      ..moveTo(17 * side, -67)
      ..quadraticBezierTo(16.5 * side, -36, 24 * side, -8);
    canvas
      ..drawPath(strap, _stroke(_outline, 10))
      ..drawPath(strap, _stroke(const Color(0xFFF59E0B), 6.6));
  }

  void _badge(Canvas canvas, Offset at, Color band) {
    final card = RRect.fromRectAndRadius(
      Rect.fromCenter(center: at, width: 15, height: 19),
      const Radius.circular(2.6),
    );
    canvas
      ..drawRRect(card, _stroke(_outline, 2.6))
      ..drawRRect(card, _fill(_white))
      ..drawRect(Rect.fromLTWH(at.dx - 7.5, at.dy - 7.5, 15, 4.5), _fill(band))
      ..drawCircle(at + const Offset(-2.6, 2.6), 2.6, _fill(_skinShade))
      ..drawLine(
        at + const Offset(2.2, 1.6),
        at + const Offset(5, 1.6),
        _stroke(const Color(0xFF94A3B8), 1.4),
      )
      ..drawLine(
        at + const Offset(2.2, 4.8),
        at + const Offset(5, 4.8),
        _stroke(const Color(0xFF94A3B8), 1.4),
      );
  }

  void _hoodie(Canvas canvas) {
    final pocket = Path()
      ..moveTo(-14, -14)
      ..lineTo(14, -14)
      ..lineTo(21, 4)
      ..lineTo(-21, 4)
      ..close();
    canvas
      ..drawPath(pocket, _fill(_dark(look.top, 0.16)))
      ..drawPath(pocket, _stroke(_dark(look.top, 0.5), 1.8))
      ..drawLine(
        const Offset(-30, 6),
        const Offset(30, 6),
        _stroke(_dark(look.top, 0.38), 6),
      );
    final string = _stroke(_white, 2.4);
    canvas
      ..drawLine(const Offset(-8, -62), const Offset(-8.5, -46), string)
      ..drawLine(const Offset(8, -62), const Offset(8.5, -48), string);
  }

  void _shirt(Canvas canvas) {
    final seam = _stroke(_dark(look.top, 0.34), 1.6);
    canvas.drawLine(const Offset(0, -62), const Offset(0, 12), seam);
    if (look.tie != null) {
      _tie(canvas, look.tie!, -8);
    } else {
      for (final y in [-46.0, -33.0, -20.0, -7.0]) {
        canvas.drawCircle(Offset(3.6, y), 1.5, _fill(_dark(look.top, 0.5)));
      }
    }
    // The belt.
    canvas
      ..drawRect(
        const Rect.fromLTRB(-30, 2, 30, 14),
        _fill(const Color(0xFF4A2A1B)),
      )
      ..drawRect(
        const Rect.fromLTRB(-5, 2.5, 5, 9),
        _fill(const Color(0xFFFBBF24)),
      );
  }

  void _collar(Canvas canvas) {
    for (final side in [-1.0, 1.0]) {
      final wing = _polygon([
        Offset(12 * side, -73),
        const Offset(0, -61),
        Offset(9 * side, -51),
        Offset(17 * side, -65),
      ]);
      canvas
        ..drawPath(wing, _stroke(_outline, 2.6))
        ..drawPath(wing, _fill(side < 0 ? _light(look.top) : look.top));
    }
  }

  void _tie(Canvas canvas, Color color, double end) {
    final knot = _polygon(const [
      Offset(-5, -62),
      Offset(5, -62),
      Offset(3.2, -53),
      Offset(-3.2, -53),
    ]);
    final blade = _polygon([
      const Offset(-3, -53),
      const Offset(3, -53),
      Offset(7, end - 7),
      Offset(0, end),
      Offset(-7, end - 7),
    ]);
    canvas
      ..drawPath(blade, _stroke(_outline, 2.6))
      ..drawPath(blade, _fill(color))
      ..save()
      ..clipPath(blade)
      ..drawRect(Rect.fromLTRB(1.2, -53, 10, end), _fill(_dark(color, 0.22)))
      ..restore()
      ..drawPath(knot, _stroke(_outline, 2.6))
      ..drawPath(knot, _fill(_light(color, 0.15)));
  }

  void _lapel(Canvas canvas, Color jacket, double side) {
    final lapel = _polygon([
      Offset(14 * side, -72),
      const Offset(1, -6),
      Offset(21 * side, -40),
      Offset(16.5 * side, -45),
      Offset(25 * side, -52),
      Offset(20 * side, -70),
    ]);
    canvas
      ..drawPath(lapel, _stroke(_outline, 2.4))
      ..drawPath(
        lapel,
        _fill(side < 0 ? _light(jacket, 0.14) : _dark(jacket, 0.12)),
      );
  }

  void _suit(Canvas canvas, Color jacket) {
    final vest = look.vest;
    final opening = _polygon(const [
      Offset(-15, -74),
      Offset(15, -74),
      Offset(1, -8),
    ]);
    canvas
      ..drawPath(opening, _fill(look.top))
      ..save()
      ..clipPath(opening);
    if (vest != null) {
      canvas
        ..drawPath(
          _polygon(const [
            Offset(-20, -50),
            Offset(0, -30),
            Offset(20, -50),
            Offset(20, 0),
            Offset(-20, 0),
          ]),
          _fill(vest),
        )
        ..drawCircle(const Offset(0, -23), 1.5, _fill(_outline));
    }
    canvas.restore();
    _tie(canvas, look.tie!, vest == null ? -14 : -29);
    _collar(canvas);
    _lapel(canvas, jacket, -1);
    _lapel(canvas, jacket, 1);
    final edge = _stroke(_dark(jacket, 0.62), 2);
    canvas
      ..drawPath(
        Path()
          ..moveTo(1, -6)
          ..quadraticBezierTo(2, 4, 8, 14),
        edge,
      )
      ..drawCircle(const Offset(-2.4, -1), 2, _fill(_outline))
      // Pocket flaps.
      ..drawLine(const Offset(-24, -4), const Offset(-14, -2.4), edge)
      ..drawLine(const Offset(24, -4), const Offset(14, -2.4), edge);
    final square = look.pocketSquare;
    if (square != null) {
      final cloth = _polygon(const [
        Offset(18, -33),
        Offset(20, -42),
        Offset(23.5, -37.5),
        Offset(27, -42),
        Offset(29, -33),
      ]);
      canvas
        ..drawPath(cloth, _stroke(_outline, 2.2))
        ..drawPath(cloth, _fill(square))
        ..drawLine(
          const Offset(17, -32.5),
          const Offset(30, -32.5),
          _stroke(_dark(jacket, 0.62), 2.6),
        );
    }
  }

  // --- age -----------------------------------------------------------------

  /// From 0 at the age [from] to 1 at the age [to].
  double _by(int from, int to) =>
      ((look.age - from) / (to - from)).clamp(0.0, 1.0);

  /// From a boy's round face to a man's.
  double get _grown => _by(18, 34);

  /// How deep the lines in the face are.
  double get _lined => _by(42, 72);

  /// How grey the hair is; the temples start first.
  double get _greyed => _by(48, 62);
  double get _greyTemples => _by(38, 48);

  /// From [young] over a cool slate to [old].
  Color _greying(Color young, Color old, double amount) {
    final slate = Color.lerp(const Color(0xFF4A4C5C), old, 0.25)!;
    return amount < 0.5
        ? Color.lerp(young, slate, amount * 2)!
        : Color.lerp(slate, old, amount * 2 - 1)!;
  }

  /// The hairline moves back from 40 on. Then he keeps it cropped, and at
  /// last the top is bare.
  static const int _croppedAge = 54;
  static const int _bareAge = 62;
  double get _bald => look.age < 40 ? 0 : 0.2 + 0.8 * _by(40, _bareAge);

  // --- head ----------------------------------------------------------------

  /// The head's middle is (0, 0): the hair starts near -44, the chin is at 38.
  void _head(Canvas canvas) {
    final turn = pose.headTurn;
    canvas
      ..save()
      ..translate(0, -74 + pose.headDrop)
      ..rotate(pose.headTilt)
      // A grown man holds his head higher.
      ..translate(turn * 1.5, -36 - 3 * _grown);
    // From a round chin to a square jaw.
    final grown = _grown;
    final jaw = 12 + 2 * grown;
    final long = 2.5 * grown;
    // The skull, which shows once the hair is gone.
    final top = look.age < 40 ? 0.0 : -6.0;
    final chin = turn * 5;
    final face = Path()
      ..moveTo(-33, -6)
      ..cubicTo(-35, -34 + top, -19, -42 + top, 0, -42 + top)
      ..cubicTo(19, -42 + top, 35, -34 + top, 33, -6)
      ..cubicTo(
        33,
        12,
        29 + 2 * grown + chin * 0.2 * grown,
        24 - 2 * grown,
        chin + jaw,
        33 + long,
      )
      ..quadraticBezierTo(chin, 41 + long - 2 * grown, chin - jaw, 33 + long)
      ..cubicTo(
        -29 - 2 * grown + chin * 0.2 * grown,
        24 - 2 * grown,
        -33,
        12,
        -33,
        -6,
      )
      ..close();

    // Behind the face, so none jumps to the front when the head turns.
    _ear(canvas, -1, turn);
    _ear(canvas, 1, turn);
    canvas
      ..drawPath(face, _ink)
      ..save()
      ..clipPath(face)
      ..drawPath(face, _fill(_skin));
    // Shade under the hair, on the far cheek and along the jaw.
    final shade = _fill(_skinShade.withValues(alpha: 0.55));
    canvas
      ..drawPath(
        Path()
          ..moveTo(36, -30)
          ..cubicTo(26, 2, 26, 18, chin + 2, 36)
          ..lineTo(chin, 50)
          ..lineTo(40, 44)
          ..close(),
        shade,
      )
      ..restore();
    _features(canvas, turn);
    _hair(canvas, turn);
    if (look.glasses) _glasses(canvas, turn);
    canvas.restore();
  }

  void _ear(Canvas canvas, double side, double turn) {
    final at = Offset(36 * side - turn * 3, 5);
    canvas
      ..drawOval(Rect.fromCenter(center: at, width: 15, height: 19), _ink)
      ..drawOval(
        Rect.fromCenter(center: at, width: 15, height: 19),
        _fill(_skin),
      )
      ..drawArc(
        Rect.fromCenter(center: at, width: 7, height: 10),
        side < 0 ? pi * 0.6 : -pi * 0.6,
        pi * 1.1,
        false,
        _stroke(_skinShade, 2),
      );
  }

  static const double _eyeY = 4;
  static double _eyeX(double side, double turn) =>
      turn * 7 + side * 14 - (side * turn > 0 ? turn * 1.6 : 0);

  void _features(Canvas canvas, double turn) {
    final middle = turn * 8;
    // Cheeks.
    for (final side in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(middle + side * 19, 17),
          width: 11,
          height: 6.5,
        ),
        _fill(const Color(0xFFFF7A6B).withValues(alpha: 0.32 - 0.22 * _grown)),
      );
      _eye(canvas, side, turn);
      _brow(canvas, side, turn);
    }
    if (_lined > 0) _lines(canvas, turn);
    // Nose.
    final nose = turn * 11;
    canvas.drawPath(
      Path()
        ..moveTo(nose - 1, 7)
        ..quadraticBezierTo(nose + 5.5, 14, nose + 3, 16)
        ..quadraticBezierTo(nose, 17.6, nose - 3, 15.6),
      _stroke(const Color(0xFFD07F58), 2.2),
    );
    _mouth(canvas, middle);
  }

  /// The lines of a life with a lot of laughing: by the eyes and, later, one
  /// on the forehead. No bags and no folds, he ages well.
  void _lines(Canvas canvas, double turn) {
    final ink = _stroke(
      const Color(0xFFC98058).withValues(alpha: 0.4 + 0.4 * _lined),
      1.6,
    );
    for (final side in [-1.0, 1.0]) {
      final eye = _eyeX(side, turn) + side * 10.5;
      final long = 2 + 2 * _lined;
      canvas.drawPath(
        Path()
          ..moveTo(eye, 3.5)
          ..lineTo(eye + side * long, 2)
          ..moveTo(eye, 7)
          ..lineTo(eye + side * long, 7.8),
        ink,
      );
    }
    if (_lined > 0.4) {
      final middle = turn * 8;
      canvas.drawPath(
        Path()
          ..moveTo(middle - 9, -23)
          ..quadraticBezierTo(middle, -25, middle + 9, -23),
        ink,
      );
    }
  }

  void _eye(Canvas canvas, double side, double turn) {
    final at = Offset(_eyeX(side, turn), _eyeY);
    final width = side * turn > 0 ? 13.0 - 1.6 * turn.abs() : 13.0;
    if (pose.joy > 0.5) {
      canvas.drawPath(
        Path()
          ..moveTo(at.dx - 7, at.dy + 3)
          ..quadraticBezierTo(at.dx, at.dy - 9, at.dx + 7, at.dy + 3),
        _stroke(_outline, 3.4),
      );
      return;
    }
    final open = pose.eyesOpen.clamp(0.0, 1.0);
    if (open < 0.12) {
      canvas.drawPath(
        Path()
          ..moveTo(at.dx - 7, at.dy + 1)
          ..quadraticBezierTo(at.dx, at.dy + 6, at.dx + 7, at.dy + 1),
        _stroke(_outline, 3),
      );
      return;
    }
    final height = (15.4 - 2 * _grown) * open;
    final white = Rect.fromLTRB(
      at.dx - width / 2,
      at.dy + 7.5 - height,
      at.dx + width / 2,
      at.dy + 7.5,
    );
    final shape = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          white,
          Radius.elliptical(width * 0.48, height * 0.48),
        ),
      );
    final iris =
        at + Offset(turn * 1.4 + pose.gaze.dx * 2.6, 0.8 + pose.gaze.dy * 2.4);
    canvas
      ..drawPath(shape, _fill(_white))
      ..save()
      ..clipPath(shape)
      ..drawCircle(iris, 5.4, _fill(const Color(0xFF7A4A21)))
      ..drawCircle(iris, 3.5, _fill(const Color(0xFF1F1220)))
      ..drawCircle(iris + const Offset(-2, -2.4), 1.8, _fill(_white))
      ..restore()
      // The upper lid with a short outer lash.
      ..drawPath(
        Path()
          ..moveTo(white.left - (side < 0 ? 1.4 : 0), white.top + 4.4 * open)
          ..quadraticBezierTo(
            at.dx,
            white.top - 3.2 * open,
            white.right + (side > 0 ? 1.4 : 0),
            white.top + 4.4 * open,
          ),
        _stroke(_outline, 3),
      );
  }

  void _brow(Canvas canvas, double side, double turn) {
    final x = _eyeX(side, turn);
    final lift = pose.browLift;
    // Sadness pulls the inner ends up.
    final worry = max(0.0, -pose.smile);
    // A frown pulls the inner ends down.
    final inner = Offset(
      x - side * 6.5,
      -9.5 + 1.2 * _grown - 4 * max(0, lift) - 4 * min(0, lift) - 5 * worry,
    );
    final outer = Offset(x + side * 8, -10 - 4.5 * lift + 2.5 * worry);
    final top = Offset(x + side * 2.6, -15.5 - 5 * lift);
    canvas.drawPath(
      Path()
        ..moveTo(inner.dx, inner.dy + 2)
        ..lineTo(inner.dx, inner.dy - 2.6)
        ..quadraticBezierTo(top.dx, top.dy - 1.6 - _grown, outer.dx, outer.dy)
        ..quadraticBezierTo(top.dx, top.dy + 3.6, inner.dx, inner.dy + 2)
        ..close(),
      Paint()
        ..color = _greying(_brownDark, _silverDark, _greyed)
        ..style = PaintingStyle.fill,
    );
  }

  void _mouth(Canvas canvas, double x) {
    final open = pose.mouthOpen.clamp(0.0, 1.0);
    final smile = pose.smile;
    if (pose.sip > 0.5) {
      // Lips pushed out to the cup.
      final lips = Rect.fromCenter(
        center: Offset(x + 5, 25),
        width: 9,
        height: 6,
      );
      canvas
        ..drawOval(lips, _stroke(const Color(0xFF8C3B34), 2.8))
        ..drawOval(lips, _fill(const Color(0xFF7A1F2B)));
      return;
    }
    if (open < 0.2) {
      // One corner a little higher: a confident smile.
      canvas.drawPath(
        Path()
          ..moveTo(x - 9, 24.5 - 1.5 * smile)
          ..quadraticBezierTo(x + 1, 25 + 7 * smile, x + 10, 24 - 4 * smile),
        _stroke(const Color(0xFF8C3B34), 2.8),
      );
      return;
    }
    final half = 10.0 + 2 * open;
    final mouth = Path()
      ..moveTo(x - half, 21)
      ..quadraticBezierTo(x, 23.5, x + half, 20)
      ..cubicTo(
        x + half - 1,
        22 + 16 * open,
        x - half + 1,
        23 + 16 * open,
        x - half,
        21,
      )
      ..close();
    canvas
      ..drawPath(mouth, _stroke(_outline, 2.6))
      ..drawPath(mouth, _fill(const Color(0xFF7A1F2B)))
      ..save()
      ..clipPath(mouth)
      ..drawOval(
        Rect.fromCenter(center: Offset(x, 34), width: 15, height: 9),
        _fill(const Color(0xFFF87171)),
      )
      ..drawRect(
        Rect.fromLTRB(x - 14, 16, x + 14, 22 + 3 * open),
        _fill(_white),
      )
      ..restore();
  }

  void _glasses(Canvas canvas, double turn) {
    final frame = _stroke(const Color(0xFF1F2937), 2.8);
    final lens = _fill(_white.withValues(alpha: 0.16));
    for (final side in [-1.0, 1.0]) {
      final x = _eyeX(side, turn);
      final rim = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(x, _eyeY + 0.6),
          width: 23 - 2.5 * max(0, side * turn),
          height: 21,
        ),
        const Radius.circular(7),
      );
      canvas
        ..drawRRect(rim, lens)
        ..drawRRect(rim, frame);
    }
    canvas.drawLine(
      Offset(_eyeX(-1, turn) + 11, _eyeY - 1),
      Offset(_eyeX(1, turn) - 11, _eyeY - 1),
      frame,
    );
    for (final side in [-1.0, 1.0]) {
      final from = _eyeX(side, turn) + side * 10.5;
      if (from.abs() < 32) {
        canvas.drawLine(
          Offset(from, _eyeY - 2),
          Offset(side * 32, _eyeY - 1),
          frame,
        );
      }
    }
  }

  /// From the right ear to the left one: high at the temples first, with some
  /// hair left in the middle.
  void _hairline(Path path, double f) {
    final corner = -37 - 6 * _bald;
    final middle = -31 - 10 * _bald;
    path
      ..lineTo(30, -9)
      ..lineTo(29, -23)
      ..cubicTo(28, -34, 23 + f, corner, 17 + f, corner)
      ..cubicTo(12 + f, corner, 9 + f, middle, f, middle)
      ..cubicTo(-9 + f, middle, -12 + f, corner, -17 + f, corner)
      ..cubicTo(-23 + f, corner, -28, -34, -29, -23)
      ..lineTo(-30, -9);
  }

  /// Nothing left on top, the sides shaved close to the skull.
  void _shavedSides(Canvas canvas) {
    const area = Rect.fromLTRB(-40, -30, 40, 2);
    final color = _greying(_brownDark, _silverDark, _greyed);
    final shaved = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color.withValues(alpha: 0), color.withValues(alpha: 0.8)],
        stops: const [0, 0.6],
      ).createShader(area);
    for (final side in [-1.0, 1.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(side * 32, 1)
          ..cubicTo(side * 32, -10, side * 32, -20, side * 27.5, -30)
          ..lineTo(side * 24, -30)
          ..cubicTo(side * 25, -19, side * 27.5, -8, side * 30, 3)
          ..close(),
        shaved,
      );
    }
    // The light on the bare head.
    canvas.drawPath(
      Path()
        ..moveTo(-22, -32)
        ..quadraticBezierTo(-15, -41, -4, -42.5),
      _stroke(_white.withValues(alpha: 0.6), 3.4),
    );
  }

  void _hair(Canvas canvas, double turn) {
    if (look.age >= _bareAge) {
      _shavedSides(canvas);
      return;
    }
    // The fringe moves with the face, the back of the hair does not.
    final f = turn * 4;
    final (
      Path outside,
      void Function(Path) fringe,
      List<Path> shine,
    ) = switch (look.age >= _croppedAge ? HairCut.crop : look.hair) {
      HairCut.messy => (
        Path()
          ..moveTo(-34, 6)
          ..cubicTo(-40, -8, -42, -22, -36, -32)
          ..lineTo(-44, -38)
          ..quadraticBezierTo(-34, -42, -29, -45)
          ..lineTo(-31, -56)
          ..quadraticBezierTo(-18, -54, -11, -52)
          ..lineTo(-4, -64)
          ..quadraticBezierTo(4, -58, 9, -52)
          ..lineTo(22, -58)
          ..quadraticBezierTo(24, -50, 27, -44)
          ..lineTo(41, -42)
          ..quadraticBezierTo(37, -34, 37, -28)
          ..cubicTo(40, -16, 38, -6, 34, 3),
        (path) => path
          ..lineTo(29, -10)
          ..lineTo(24 + f, -21)
          ..lineTo(19 + f, -9)
          ..quadraticBezierTo(12 + f, -14, 9 + f, -23)
          ..quadraticBezierTo(5 + f, -14, -2 + f, -9)
          ..quadraticBezierTo(-5 + f, -15, -5 + f, -22)
          ..quadraticBezierTo(-12 + f, -12, -20 + f, -8)
          ..quadraticBezierTo(-21 + f, -14, -20 + f, -19)
          ..quadraticBezierTo(-28, -10, -29, 6),

        [
          Path()
            ..moveTo(-24, -40)
            ..quadraticBezierTo(-14, -46, -4, -45),
          Path()
            ..moveTo(3, -46)
            ..quadraticBezierTo(12, -45, 18, -40),
        ],
      ),
      // Short all over, with a choppy fringe.
      HairCut.crop => (
        Path()
          ..moveTo(-34, 2)
          ..cubicTo(-38, -12, -38, -28, -33, -37)
          ..cubicTo(-28, -48, -14, -53, 0, -53)
          ..cubicTo(16, -53, 30, -48, 34, -37)
          ..cubicTo(38, -26, 38, -12, 34, 1),
        (path) => path
          ..lineTo(30.5, -8)
          ..lineTo(29, -20)
          ..lineTo(22 + f, -26)
          ..lineTo(17 + f, -19)
          ..lineTo(9 + f, -26)
          ..lineTo(3 + f, -18)
          ..lineTo(-4 + f, -26)
          ..lineTo(-10 + f, -19)
          ..lineTo(-17 + f, -26)
          ..lineTo(-23 + f, -20)
          ..lineTo(-29, -22)
          ..lineTo(-30.5, 2),

        [
          Path()
            ..moveTo(-24, -36)
            ..quadraticBezierTo(-16, -44, -6, -45),
        ],
      ),
      // Flat and neatly combed over from a sharp parting.
      HairCut.sidePart => (
        Path()
          ..moveTo(-33, 3)
          ..cubicTo(-37, -12, -37, -26, -34, -35)
          ..cubicTo(-31, -45, -25, -49, -18, -50)
          ..cubicTo(-6, -59, 22, -60, 34, -48)
          ..cubicTo(41, -40, 39, -26, 36, -19)
          ..cubicTo(37, -12, 36, -6, 33, 1),
        (path) => path
          ..lineTo(30, -9)
          ..lineTo(28.5, -19)
          ..cubicTo(14 + f, -20, -8 + f, -27, -17 + f, -41)
          ..cubicTo(-20 + f, -33, -26, -28, -28.5, -17)
          ..lineTo(-29.5, 3),

        [
          Path()
            ..moveTo(-9, -44)
            ..cubicTo(0, -35, 16, -29, 30, -28),
          Path()
            ..moveTo(-3, -50)
            ..cubicTo(8, -43, 22, -39, 34, -38),
        ],
      ),
      // High in front, swept up and over.
      HairCut.quiff => (
        Path()
          ..moveTo(-33, 3)
          ..cubicTo(-37, -12, -37, -24, -34, -32)
          ..cubicTo(-37, -46, -22, -56, -6, -59)
          ..cubicTo(8, -68, 32, -68, 38, -54)
          ..cubicTo(43, -44, 37, -34, 34, -28)
          ..cubicTo(37, -18, 36, -8, 33, 1),
        (path) => path
          ..lineTo(30, -10)
          ..lineTo(28, -25)
          ..cubicTo(20 + f, -33, 4 + f, -35, -8 + f, -31)
          ..quadraticBezierTo(-18 + f, -28, -23 + f, -22)
          ..lineTo(-28, -15)
          ..lineTo(-29.5, 3),

        [
          Path()
            ..moveTo(-26, -34)
            ..cubicTo(-18, -48, 2, -50, 20, -59),
          Path()
            ..moveTo(-12, -38)
            ..cubicTo(2, -44, 16, -44, 29, -52),
        ],
      ),
      // Short, brushed up at the front.
      HairCut.brushUp => (
        Path()
          ..moveTo(-33, 2)
          ..cubicTo(-36, -9, -37, -20, -34.5, -30)
          ..cubicTo(-34, -38, -31, -44, -26, -47)
          ..lineTo(-24, -54)
          ..lineTo(-15, -52)
          ..lineTo(-10, -60)
          ..lineTo(-1, -55)
          ..lineTo(6, -63)
          ..lineTo(14, -56)
          ..lineTo(23, -61)
          ..lineTo(27, -51)
          ..cubicTo(33, -45, 35.5, -37, 35, -28)
          ..cubicTo(37, -19, 36, -9, 33, 1),
        (path) => path
          ..lineTo(30, -9)
          ..lineTo(28.5, -23)
          ..cubicTo(26, -29, 19 + f, -32.5, 10 + f, -33)
          ..cubicTo(2 + f, -33.5, -10 + f, -33.5, -17 + f, -32)
          ..cubicTo(-23 + f, -31, -27, -28, -28.5, -22)
          ..lineTo(-30, -8),
        [
          Path()
            ..moveTo(-19, -38)
            ..lineTo(-16, -45),
          Path()
            ..moveTo(-5, -40)
            ..lineTo(-1, -48),
          Path()
            ..moveTo(9, -40)
            ..lineTo(14, -48),
        ],
      ),
      // Longer on top, in loose waves to one side.
      HairCut.waves => (
        Path()
          ..moveTo(-33, 3)
          ..cubicTo(-36, -9, -37, -18, -35, -26)
          ..cubicTo(-43, -34, -40, -46, -31, -49)
          ..cubicTo(-28, -59, -16, -62, -8, -58)
          ..cubicTo(-1, -67, 16, -67, 21, -58)
          ..cubicTo(32, -60, 41, -50, 37, -40)
          ..cubicTo(42, -34, 39, -28, 35, -25)
          ..cubicTo(37, -16, 36, -8, 33, 1),
        (path) => path
          ..lineTo(30, -9)
          ..lineTo(29, -19)
          ..cubicTo(28, -25, 22 + f, -29, 15 + f, -29)
          ..cubicTo(11 + f, -29, 7 + f, -28, 4 + f, -25)
          ..cubicTo(3 + f, -34, -8 + f, -37, -15 + f, -36)
          ..cubicTo(-22 + f, -33, -27, -27, -28.5, -17)
          ..lineTo(-29.5, 3),
        [
          Path()
            ..moveTo(-28, -39)
            ..cubicTo(-23, -47, -14, -49, -6, -45)
            ..cubicTo(1, -41, 6, -39, 13, -41),
          Path()
            ..moveTo(-5, -53)
            ..cubicTo(3, -56, 10, -54, 16, -50)
            ..cubicTo(21, -46, 26, -46, 31, -48),
        ],
      ),
      // Full on top and brushed over to the other side, short by the ears.
      HairCut.swept => (
        Path()
          ..moveTo(-33, 2)
          ..cubicTo(-36, -8, -37, -18, -35, -27)
          ..cubicTo(-46, -36, -43, -55, -27, -59)
          ..cubicTo(-12, -69, 14, -67, 26, -57)
          ..cubicTo(36, -52, 38, -38, 35, -27)
          ..cubicTo(37, -18, 36, -8, 33, 1),
        (path) => path
          ..lineTo(30, -9)
          ..lineTo(28.5, -20)
          ..cubicTo(26, -28, 22 + f, -34, 15 + f, -39)
          ..cubicTo(4 + f, -30, -14 + f, -27, -25, -27)
          ..lineTo(-28.5, -18)
          ..lineTo(-29.5, 2),

        [
          Path()
            ..moveTo(16, -46)
            ..cubicTo(4, -37, -14, -34, -29, -36),
          Path()
            ..moveTo(15, -55)
            ..cubicTo(0, -45, -16, -43, -34, -46),
        ],
      ),
    };
    final Path shape;
    if (_bald == 0) {
      shape = outside;
      fringe(shape);
    } else {
      // Thinner on top, with the hairline further and further back.
      final flat = 1 - 0.14 * _bald;
      shape = outside.transform(
        (Matrix4.identity()
              ..translateByDouble(0, -28 * (1 - flat), 0, 1)
              ..scaleByDouble(1, flat, 1, 1))
            .storage,
      );
      _hairline(shape, f);
    }
    shape.close();
    canvas
      ..drawPath(shape, _ink)
      ..save()
      ..clipPath(shape)
      ..drawPath(shape, _fill(_greying(_brown, _silver, _greyed)))
      // The far side, away from the light.
      ..drawPath(
        Path()
          ..moveTo(26, -70)
          ..cubicTo(20, -44, 32, -30, 24, 10)
          ..lineTo(50, 10)
          ..lineTo(50, -70)
          ..close(),
        _fill(_greying(_brownDark, _silverDark, _greyed)),
      );
    // The hair by the ears: shaved, or grey before the rest.
    void sides(Color color, double amount) {
      const area = Rect.fromLTRB(-50, -36, 50, 16);
      canvas.drawRect(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              color.withValues(alpha: 0),
              color.withValues(alpha: amount),
            ],
            stops: const [0.05, 0.45],
          ).createShader(area),
      );
    }

    if (_greyTemples > 0) sides(_silver, 0.95 * _greyTemples);
    final light = _greying(_brownLight, _silverLight, _by(40, 56));
    for (final path in shine) {
      canvas.drawPath(path, _stroke(light, 3.4));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(CharacterPainter old) =>
      old.look != look || old.pose != pose;
}

/// How an arm meets the body, for its angle of the moment.
class _Shoulder {
  _Shoulder({
    required this.side,
    required this.from,
    required this.body,
    required Offset elbow,
    required double angle,
  }) : _along = (elbow - from) / max((elbow - from).distance, 1),
       // Hanging, the sleeve and the chest are one piece at the top. Raised,
       // the lower edge of the arm begins right at the shoulder.
       _start = 12 - 12 * ((angle - 0.45) / 0.65).clamp(0.0, 1.0);

  /// Of the sleeve at the top.
  static const double radius = 11.2;

  /// -1 for the left arm, 1 for the right one.
  final int side;
  final Offset from;
  final Path body;
  final Offset _along;

  /// Where along the arm its lower edge begins.
  final double _start;

  /// A place [far] along the arm and [down] towards its lower edge.
  Offset _at(double far, double down) =>
      from +
      _along * far +
      Offset(-_along.dy, _along.dx) * (down * side.toDouble());

  /// How thick the arm is [far] along it; it gets thinner to the elbow.
  static double _edge(double far) => radius - 0.045 * max(0, far);

  /// The places where the arm has an outline: everywhere but where the
  /// sleeve and the chest are one.
  List<Path> get outlined {
    Path butNot(void Function(Path) add) {
      final path = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(const Rect.fromLTRB(-300, -400, 300, 300));
      add(path);
      return path;
    }

    return [
      // The upper edge only shows outside the body,
      butNot((path) => path.addPath(body, Offset.zero)),
      // the lower one also on it.
      butNot(
        (path) => path.addPolygon([
          _at(-20, -30),
          _at(-20, 30),
          _at(_start, 30),
          _at(_start, 0),
          _at(60, 0),
          _at(60, -30),
        ], true),
      ),
    ];
  }

  /// Behind the arm's first point, where the sleeve ends in the chest.
  Path get end => Path()
    ..addPolygon([_at(-20, -20), _at(0, -20), _at(0, 20), _at(-20, 20)], true);

  /// The part of the sleeve without a shaded side.
  Path get lit => Path()
    ..addPolygon([
      _at(-12, side < 0 ? -12 : 0),
      if (side < 0) ...[_at(0, -12), _at(13, -7)],
      _at(side < 0 ? 13 : 0, 0),
      _at(_start + 18, 0),
      _at(_start + 18, _edge(_start + 18) - 5.2),
      _at(_start, _edge(_start) - 0.85),
      _at(_start - 6, 12),
      _at(-12, 12),
    ], true);

  /// The end of the lower edge, running out to a point in the chest.
  Path get crease {
    final edge = _edge(_start);
    final (a, tip, b) = (
      _at(_start + 0.5, edge - 0.85),
      _at(_start - 7, edge - 0.6),
      _at(_start + 0.5, edge + 1.7),
    );
    final bend = _at(_start - 3, edge + 1.3);
    return Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(tip.dx, tip.dy)
      ..quadraticBezierTo(bend.dx, bend.dy, b.dx, b.dy)
      ..close();
  }
}
