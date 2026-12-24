import 'dart:math';

import 'package:material_ui/material_ui.dart';

enum _Hair { messy, short, sidePart, slick }

/// What the character wears in one career role.
@immutable
class _Look {
  const _Look({
    required this.age,
    required this.top,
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
    this.pocketSquare,
    this.watch,
    this.sunglasses = false,
  });

  /// Age in years: the face grows a little longer with age, clean-shaven
  /// and still young at 35.
  final int age;

  /// The hoodie or the shirt.
  final Color top;
  final _Hair hair;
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
  final Color? pocketSquare;
  final Color? watch;
  final bool sunglasses;
}

/// One look for each career role, from Trainee to Executive: from a hoodie
/// and a visitor lanyard up to a black suit and a gold tie.
const Map<String, _Look> _looks = {
  'Trainee': _Look(
    age: 18,
    top: Color(0xFF14B8A6),
    hair: _Hair.messy,
    hoodie: true,
    lanyard: true,
    backpack: true,
  ),
  'Junior': _Look(
    age: 19,
    top: Color(0xFF7DD3FC),
    hair: _Hair.short,
    rolledSleeves: true,
    badge: true,
  ),
  'Middle': _Look(
    age: 22,
    top: Color(0xFFF8FAFC),
    hair: _Hair.sidePart,
    tie: Color(0xFF2563EB),
    glasses: true,
    coffee: true,
  ),
  'Senior': _Look(
    age: 25,
    top: Color(0xFFF8FAFC),
    hair: _Hair.sidePart,
    jacket: Color(0xFF6B7280),
    tie: Color(0xFFDC2626),
  ),
  'Partner': _Look(
    age: 29,
    top: Color(0xFFF8FAFC),
    hair: _Hair.slick,
    jacket: Color(0xFF334155),
    tie: Color(0xFF9F1239),
    pocketSquare: Color(0xFF5EEAD4),
    watch: Color(0xFFCBD5E1),
  ),
  'General Partner': _Look(
    age: 30,
    top: Color(0xFFF8FAFC),
    hair: _Hair.slick,
    jacket: Color(0xFF1E3A8A),
    vest: Color(0xFF1E40AF),
    tie: Color(0xFF7C3AED),
    pocketSquare: Color(0xFFF8FAFC),
    watch: Color(0xFFF5B301),
  ),
  'Executive': _Look(
    age: 35,
    top: Color(0xFFF8FAFC),
    hair: _Hair.slick,
    jacket: Color(0xFF111827),
    tie: Color(0xFFF5B301),
    pocketSquare: Color(0xFFF5B301),
    watch: Color(0xFFF5B301),
    sunglasses: true,
  ),
};

/// The player's character, drawn in code. The look changes with the career
/// role, so a promotion is visible at a glance.
class Character extends StatelessWidget {
  const Character({
    required this.role,
    this.size = 140,
    this.cheering = false,
    super.key,
  });

  final String role;
  final double size;

  /// Arms up, eyes closed with joy and a big open smile.
  final bool cheering;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Your character, dressed as a $role',
      child: CustomPaint(
        size: Size(size, size),
        painter: _CharacterPainter(
          look: _looks[role] ?? _looks['Trainee']!,
          cheering: cheering,
        ),
      ),
    );
  }
}

class _CharacterPainter extends CustomPainter {
  _CharacterPainter({required this.look, required this.cheering});

  final _Look look;
  final bool cheering;

  static const _skin = Color(0xFFF2C094);
  static const _skinShade = Color(0xFFE0A877);
  static const _hairColor = Color(0xFF4A2F22);
  static const _ink = Color(0xFF2B2B2B);

  late double _s;

  Offset _p(double x, double y) => Offset(x * _s, y * _s);
  Paint _fill(Color c) => Paint()..color = c;
  Color _darker(Color c, [double by = 0.18]) =>
      Color.lerp(c, Colors.black, by)!;

  Path _poly(List<(double, double)> points) {
    final path = Path()..moveTo(points.first.$1 * _s, points.first.$2 * _s);
    for (final (x, y) in points.skip(1)) {
      path.lineTo(x * _s, y * _s);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    _s = size.width / 100;

    // Shadow on the ground.
    canvas.drawOval(
      Rect.fromCenter(center: _p(50, 97), width: 60 * _s, height: 6 * _s),
      _fill(Colors.black.withValues(alpha: 0.10)),
    );

    final outer = look.jacket ?? look.top;

    // The hood lies behind the neck.
    if (look.hoodie) {
      canvas.drawOval(
        Rect.fromCenter(center: _p(50, 53), width: 34 * _s, height: 12 * _s),
        _fill(_darker(look.top, 0.25)),
      );
    }

    // Neck.
    canvas.drawRect(
      Rect.fromLTRB(45 * _s, 42 * _s, 55 * _s, 56 * _s),
      _fill(_skinShade),
    );

    // Body.
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTRB(26 * _s, 52 * _s, 74 * _s, 98 * _s),
        topLeft: Radius.circular(14 * _s),
        topRight: Radius.circular(14 * _s),
        bottomLeft: Radius.circular(4 * _s),
        bottomRight: Radius.circular(4 * _s),
      ),
      _fill(outer),
    );

    if (look.hoodie) {
      _hoodie(canvas);
    } else if (look.jacket != null) {
      _suit(canvas, look.jacket!);
    } else {
      _shirt(canvas);
    }
    if (look.backpack) _backpack(canvas);
    if (look.lanyard) _lanyard(canvas);
    if (look.badge) _badge(canvas, 58, 68);

    _arms(canvas, outer);
    _head(canvas);
  }

  void _hoodie(Canvas canvas) {
    final dark = _fill(_darker(look.top));
    // Front pocket.
    canvas.drawRRect(
      RRect.fromLTRBR(
        37 * _s,
        80 * _s,
        63 * _s,
        93 * _s,
        Radius.circular(4 * _s),
      ),
      dark,
    );
    // Drawstrings.
    final string = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.6 * _s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(_p(46, 56), _p(45, 68), string);
    canvas.drawLine(_p(54, 56), _p(55, 68), string);
  }

  void _shirt(Canvas canvas) {
    _collar(canvas);
    if (look.tie != null) {
      _tie(canvas, 84);
    } else {
      for (var y = 63.0; y < 95; y += 8) {
        canvas.drawCircle(_p(50, y), 1 * _s, _fill(_darker(look.top, 0.3)));
      }
    }
  }

  void _collar(Canvas canvas) {
    final collar = _fill(_darker(look.top, 0.08));
    canvas.drawPath(_poly([(44, 52), (50, 58), (42.5, 60)]), collar);
    canvas.drawPath(_poly([(56, 52), (50, 58), (57.5, 60)]), collar);
  }

  void _tie(Canvas canvas, double end) {
    final tie = _fill(look.tie!);
    canvas.drawPath(_poly([(48, 56), (52, 56), (51.5, 60), (48.5, 60)]), tie);
    canvas.drawPath(
      _poly([(48.5, 60), (51.5, 60), (54, end - 5), (50, end), (46, end - 5)]),
      tie,
    );
  }

  void _suit(Canvas canvas, Color jacket) {
    final vest = look.vest;
    // The open front of the jacket, with the shirt (and vest) inside.
    canvas.drawPath(
      _poly([(41, 52), (59, 52), (50, 86)]),
      _fill(vest ?? look.top),
    );
    if (vest != null) {
      canvas.drawPath(
        _poly([(43.5, 52), (56.5, 52), (50, 70)]),
        _fill(look.top),
      );
    }
    _collar(canvas);
    if (look.tie != null) _tie(canvas, vest != null ? 71 : 84);
    if (vest != null) {
      for (final y in [76.0, 81.0]) {
        canvas.drawCircle(_p(50, y), 0.9 * _s, _fill(_darker(vest, 0.4)));
      }
    }
    // Lapels.
    final lapel = _fill(_darker(jacket, 0.22));
    canvas.drawPath(_poly([(41, 52), (50, 86), (40, 70), (36, 56)]), lapel);
    canvas.drawPath(_poly([(59, 52), (50, 86), (60, 70), (64, 56)]), lapel);
    // Buttons.
    for (final y in [89.0, 94.0]) {
      canvas.drawCircle(_p(50, y), 1.1 * _s, _fill(_darker(jacket, 0.45)));
    }
    final square = look.pocketSquare;
    if (square != null) {
      canvas.drawRect(
        Rect.fromLTRB(60 * _s, 68 * _s, 68 * _s, 70 * _s),
        _fill(_darker(jacket, 0.3)),
      );
      canvas.drawPath(
        _poly([(61, 68), (63, 64.5), (64.5, 66.5), (66.5, 64), (67, 68)]),
        _fill(square),
      );
    }
  }

  void _backpack(Canvas canvas) {
    final strap = Paint()
      ..color = const Color(0xFF374151)
      ..strokeWidth = 4 * _s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(_p(35, 55), _p(34, 95), strap);
    canvas.drawLine(_p(65, 55), _p(66, 95), strap);
  }

  void _lanyard(Canvas canvas) {
    final cord = Paint()
      ..color = const Color(0xFFF97316)
      ..strokeWidth = 1.6 * _s
      ..style = PaintingStyle.stroke;
    canvas.drawPath(
      Path()
        ..moveTo(43 * _s, 54 * _s)
        ..lineTo(50 * _s, 72 * _s)
        ..lineTo(57 * _s, 54 * _s),
      cord,
    );
    _badge(canvas, 45, 72, visitor: true);
  }

  /// An ID card with its top-left corner at ([x], [y]).
  void _badge(Canvas canvas, double x, double y, {bool visitor = false}) {
    canvas.drawRRect(
      RRect.fromLTRBR(
        x * _s,
        y * _s,
        (x + 10) * _s,
        (y + 12) * _s,
        Radius.circular(1.5 * _s),
      ),
      _fill(Colors.white),
    );
    canvas.drawRect(
      Rect.fromLTRB(x * _s, y * _s, (x + 10) * _s, (y + 3.5) * _s),
      _fill(visitor ? const Color(0xFFF97316) : const Color(0xFF2563EB)),
    );
    canvas.drawCircle(
      _p(x + 5, y + 7.5),
      2 * _s,
      _fill(const Color(0xFFCBD5E1)),
    );
  }

  void _arms(Canvas canvas, Color sleeve) {
    final sleevePaint = Paint()
      ..color = _darker(sleeve, 0.1)
      ..strokeWidth = 9 * _s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final forearm = Paint()
      ..color = _skin
      ..strokeWidth = 7 * _s
      ..strokeCap = StrokeCap.round;

    void arm(Offset shoulder, Offset elbow, Offset hand, {bool left = true}) {
      final path = Path()
        ..moveTo(shoulder.dx, shoulder.dy)
        ..lineTo(elbow.dx, elbow.dy);
      if (look.rolledSleeves) {
        canvas.drawPath(path, sleevePaint);
        canvas.drawLine(elbow, hand, forearm);
      } else {
        path.lineTo(hand.dx, hand.dy);
        canvas.drawPath(path, sleevePaint);
      }
      final watch = look.watch;
      if (watch != null && left) {
        final at = Offset.lerp(elbow, hand, 0.78)!;
        canvas.drawCircle(at, 3 * _s, _fill(watch));
        canvas.drawCircle(at, 1.6 * _s, _fill(Colors.white));
      }
      canvas.drawCircle(hand, 4.6 * _s, _fill(_skin));
    }

    if (cheering) {
      // Both hands high above the head.
      arm(_p(31, 59), _p(20, 40), _p(13, 20));
      arm(_p(69, 59), _p(80, 40), _p(87, 20), left: false);
      return;
    }
    arm(_p(30, 60), _p(26, 76), _p(25, 91));
    if (look.coffee) {
      // Holding a coffee in front of the chest.
      arm(_p(70, 60), _p(76, 80), _p(64, 77), left: false);
      final cup = RRect.fromLTRBR(
        59 * _s,
        64 * _s,
        69 * _s,
        77 * _s,
        Radius.circular(1.5 * _s),
      );
      canvas.drawRRect(cup, _fill(const Color(0xFFD6A46B)));
      canvas.drawRect(
        Rect.fromLTRB(58 * _s, 62 * _s, 70 * _s, 65 * _s),
        _fill(const Color(0xFF3F2A1D)),
      );
      canvas.drawRect(
        Rect.fromLTRB(59 * _s, 68 * _s, 69 * _s, 72 * _s),
        _fill(const Color(0xFF16A34A)),
      );
      canvas.drawCircle(_p(64, 77), 4.6 * _s, _fill(_skin));
    } else {
      arm(_p(70, 60), _p(74, 76), _p(75, 91), left: false);
    }
  }

  static const _eye = Color(0xFF3B2A25);

  /// How far each eye is from the middle of the face, and how high.
  static const double _eyeX = 5.2;
  static const double _eyeY = 31.8;

  /// A calm face: small eyes, relaxed eyebrows and a slightly crooked smile.
  void _head(Canvas canvas) {
    canvas
      ..save()
      ..translate(50 * _s, 47 * _s)
      ..scale(1.06)
      ..translate(-50 * _s, -45 * _s);
    for (final x in [36.0, 64.0]) {
      canvas.drawCircle(_p(x, 32), 3.4 * _s, _fill(_skin));
      canvas.drawCircle(_p(x, 32), 1.8 * _s, _fill(_skinShade));
    }
    // The jaw grows a little longer and stronger with age.
    final grown = (look.age - 18).clamp(0, 17) / 17;
    final jaw = Radius.elliptical((13.5 - 2 * grown) * _s, 14.5 * _s);
    canvas.drawRRect(
      RRect.fromLTRBAndCorners(
        35.8 * _s,
        15 * _s,
        64.2 * _s,
        (45 + 1.3 * grown) * _s,
        topLeft: Radius.circular(14 * _s),
        topRight: Radius.circular(14 * _s),
        bottomLeft: jaw,
        bottomRight: jaw,
      ),
      _fill(_skin),
    );
    _hair(canvas);
    for (final side in [-1.0, 1.0]) {
      _eyeAndBrow(canvas, side);
    }
    // Nose.
    canvas.drawArc(
      Rect.fromCenter(center: _p(50, 35.6), width: 2.8 * _s, height: 2 * _s),
      0.2,
      pi - 0.4,
      false,
      _stroke(_skinShade, 1.1),
    );
    if (cheering) {
      _laugh(canvas);
    } else {
      canvas.drawPath(
        Path()
          ..moveTo(46.6 * _s, 39.6 * _s)
          ..quadraticBezierTo(50.8 * _s, 41.9 * _s, 54.2 * _s, 38.6 * _s),
        _stroke(const Color(0xFF8A4B3A), 1.25),
      );
    }
    if (look.glasses) _glasses(canvas);
    canvas.restore();
  }

  Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width * _s
    ..strokeCap = StrokeCap.round;

  /// The left ([side] -1) or right ([side] 1) eye with its eyebrow.
  void _eyeAndBrow(Canvas canvas, double side) {
    final x = 50 + side * _eyeX;
    if (cheering) {
      // Closed with joy.
      canvas.drawArc(
        Rect.fromCenter(center: _p(x, _eyeY), width: 5.4 * _s, height: 5 * _s),
        pi + 0.2,
        pi - 0.4,
        false,
        _stroke(_eye, 1.5),
      );
    } else {
      canvas.drawOval(
        Rect.fromCenter(
          center: _p(x, _eyeY),
          width: 2.5 * _s,
          height: 3.3 * _s,
        ),
        _fill(_eye),
      );
    }
    const browY = _eyeY - 4.85;
    canvas.drawPath(
      Path()
        ..moveTo((x - side * 2.1) * _s, (browY + 0.1) * _s)
        ..quadraticBezierTo(
          (x + side * 0.4) * _s,
          (browY - 1.3) * _s,
          (x + side * 2.5) * _s,
          (browY + 0.5) * _s,
        ),
      _stroke(_hairColor, 1.3),
    );
  }

  /// A wide open smile with the upper teeth showing.
  void _laugh(Canvas canvas) {
    final mouth = Path()
      ..moveTo(45 * _s, 38.4 * _s)
      ..quadraticBezierTo(50 * _s, 39.3 * _s, 55 * _s, 38.4 * _s)
      ..cubicTo(54 * _s, 44.8 * _s, 46 * _s, 44.8 * _s, 45 * _s, 38.4 * _s)
      ..close();
    canvas
      ..drawPath(mouth, _fill(const Color(0xFF8A2F2B)))
      ..save()
      ..clipPath(mouth)
      ..drawRect(
        Rect.fromLTRB(40 * _s, 36 * _s, 60 * _s, 39.9 * _s),
        _fill(Colors.white),
      )
      ..restore();
  }

  void _glasses(Canvas canvas) {
    final frame = _stroke(_ink, 1.1);
    for (final side in [-1.0, 1.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: _p(50 + side * (_eyeX + 0.3), _eyeY),
            width: 9.4 * _s,
            height: 8.4 * _s,
          ),
          Radius.circular(3.4 * _s),
        ),
        frame,
      );
    }
    canvas.drawLine(_p(48, _eyeY - 0.6), _p(52, _eyeY - 0.6), frame);
  }

  void _hair(Canvas canvas) {
    final hair = _fill(_hairColor);
    switch (look.hair) {
      case _Hair.messy:
        canvas.drawPath(
          Path()
            ..moveTo(36 * _s, 30 * _s)
            ..quadraticBezierTo(35 * _s, 12 * _s, 50 * _s, 13 * _s)
            ..quadraticBezierTo(65 * _s, 12 * _s, 64 * _s, 30 * _s)
            ..lineTo(61 * _s, 22 * _s)
            ..lineTo(57 * _s, 24 * _s)
            ..lineTo(54 * _s, 20 * _s)
            ..lineTo(49 * _s, 24 * _s)
            ..lineTo(45 * _s, 20 * _s)
            ..lineTo(41 * _s, 24 * _s)
            ..lineTo(38 * _s, 22 * _s)
            ..close(),
          hair,
        );
        // Tufts sticking up.
        canvas.drawPath(_poly([(41, 15), (43, 8), (46, 14)]), hair);
        canvas.drawPath(_poly([(48, 13), (52, 6), (54, 13)]), hair);
        canvas.drawPath(_poly([(56, 14), (60, 9), (60, 17)]), hair);
      case _Hair.short:
        canvas.drawPath(
          Path()
            ..moveTo(36 * _s, 29 * _s)
            ..quadraticBezierTo(35 * _s, 12 * _s, 50 * _s, 13 * _s)
            ..quadraticBezierTo(65 * _s, 12 * _s, 64 * _s, 29 * _s)
            ..quadraticBezierTo(60 * _s, 20 * _s, 50 * _s, 21 * _s)
            ..quadraticBezierTo(40 * _s, 20 * _s, 36 * _s, 29 * _s)
            ..close(),
          hair,
        );
      case _Hair.sidePart:
        canvas.drawPath(
          Path()
            ..moveTo(36 * _s, 29 * _s)
            ..quadraticBezierTo(35 * _s, 12 * _s, 50 * _s, 12.5 * _s)
            ..quadraticBezierTo(65 * _s, 12 * _s, 64 * _s, 29 * _s)
            ..quadraticBezierTo(62 * _s, 21 * _s, 56 * _s, 19 * _s)
            ..quadraticBezierTo(46 * _s, 22 * _s, 36 * _s, 29 * _s)
            ..close(),
          hair,
        );
        canvas.drawLine(
          _p(44, 14.5),
          _p(42, 21),
          Paint()
            ..color = _darker(_hairColor, 0.4)
            ..strokeWidth = 0.9 * _s,
        );
      case _Hair.slick:
        canvas.drawPath(
          Path()
            ..moveTo(36 * _s, 28 * _s)
            ..quadraticBezierTo(35 * _s, 11.5 * _s, 50 * _s, 12 * _s)
            ..quadraticBezierTo(65 * _s, 11.5 * _s, 64 * _s, 28 * _s)
            ..quadraticBezierTo(59 * _s, 19.5 * _s, 50 * _s, 19 * _s)
            ..quadraticBezierTo(41 * _s, 19.5 * _s, 36 * _s, 28 * _s)
            ..close(),
          hair,
        );
        // Shine of the gel.
        canvas.drawArc(
          Rect.fromCenter(center: _p(48, 17), width: 14 * _s, height: 6 * _s),
          pi + 0.4,
          1.6,
          false,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2 * _s
            ..strokeCap = StrokeCap.round,
        );
    }
    if (look.sunglasses) {
      // Pushed up on top of the head.
      final lens = _fill(const Color(0xFF0F172A));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: _p(44, 14), width: 10 * _s, height: 5 * _s),
          Radius.circular(2.5 * _s),
        ),
        lens,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: _p(56, 14), width: 10 * _s, height: 5 * _s),
          Radius.circular(2.5 * _s),
        ),
        lens,
      );
      canvas.drawLine(
        _p(48, 13.5),
        _p(52, 13.5),
        Paint()
          ..color = const Color(0xFF0F172A)
          ..strokeWidth = 1.2 * _s,
      );
    }
  }

  @override
  bool shouldRepaint(_CharacterPainter old) =>
      old.look != look || old.cheering != cheering;
}
