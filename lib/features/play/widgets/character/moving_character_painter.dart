import 'dart:math';

import 'package:flutter/rendering.dart';

import 'character_motion.dart';
import 'character_painter.dart';

/// Draws a [CharacterMotion]: the character in its pose of the moment and
/// what flies around it. Repaints by itself, without rebuilding widgets.
class MovingCharacterPainter extends CustomPainter {
  MovingCharacterPainter(this.motion) : super(repaint: motion);

  final CharacterMotion motion;

  static const _outline = Color(0xFF2B1B2C);

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.height / CharacterPainter.unitsTall;
    final feet = Offset(size.width / 2, size.height - 4 * unit);
    void sparks(bool Function(SparkKind) which) {
      canvas
        ..save()
        ..translate(feet.dx, feet.dy)
        ..scale(unit);
      for (final s in motion.sparks) {
        if (which(s.kind)) _spark(canvas, s);
      }
      canvas.restore();
    }

    sparks((kind) => kind == SparkKind.dust);
    CharacterPainter(look: motion.look, pose: motion.pose).paint(canvas, size);
    canvas
      ..save()
      ..translate(feet.dx, feet.dy)
      ..scale(unit);
    _cloud(canvas);
    canvas.restore();
    sparks((kind) => kind != SparkKind.dust);
  }

  /// All puffs as one cloud: first the outlines, then the white on top.
  void _cloud(Canvas canvas) {
    final puffs = motion.sparks.where((s) => s.kind == SparkKind.cloud);
    for (final (grow, color) in const [
      (3.4, _outline),
      (0.0, Color(0xFFDCE4F0)),
      (-5.0, Color(0xFFFFFFFF)),
    ]) {
      for (final s in puffs) {
        // Quickly big, then slowly shrinking to nothing.
        final size = min(s.age / 0.09, 1.0) * s.alpha;
        final r = 34 * s.size * size + grow * size;
        if (r > 0) canvas.drawCircle(s.position, r, Paint()..color = color);
      }
    }
  }

  void _spark(Canvas canvas, Spark spark) {
    final alpha = spark.alpha;
    Paint fill(Color c) => Paint()..color = c.withValues(alpha: alpha);
    Paint line(Color c, double width) => fill(c)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..save()
      ..translate(spark.position.dx, spark.position.dy);
    switch (spark.kind) {
      case SparkKind.bill:
        // Tumbling: it also turns away from the player and back.
        canvas
          ..rotate(spark.angle)
          ..scale(1, 0.35 + 0.65 * cos(spark.age * 9).abs());
        final note = RRect.fromLTRBR(
          -13,
          -7.5,
          13,
          7.5,
          const Radius.circular(2.5),
        );
        canvas
          ..drawRRect(note, line(_outline, 3.4))
          ..drawRRect(note, fill(const Color(0xFF34D27B)))
          ..drawRRect(note.deflate(2.4), line(const Color(0xFFB9F6D0), 1.4))
          ..drawCircle(Offset.zero, 3.4, fill(const Color(0xFFB9F6D0)));
      case SparkKind.star:
        canvas
          ..rotate(spark.angle)
          ..scale(spark.size);
        final star = Path();
        for (var i = 0; i < 8; i++) {
          final r = i.isEven ? 9.0 : 3.2;
          final at = Offset(cos(i * pi / 4) * r, sin(i * pi / 4) * r);
          i == 0 ? star.moveTo(at.dx, at.dy) : star.lineTo(at.dx, at.dy);
        }
        star.close();
        canvas
          ..drawPath(star, line(_outline, 3))
          ..drawPath(star, fill(const Color(0xFFFFD54A)));
      case SparkKind.dust:
        final r = 5 + 14 * spark.age;
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 2.6 * r, height: 1.5 * r),
          Paint()
            ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.6 * alpha),
        );
      case SparkKind.cloud:
        break; // Drawn together, see _cloud.
      case SparkKind.sleep:
        final s = 5 + 4 * spark.age;
        final z = Path()
          ..moveTo(-s, -s)
          ..lineTo(s, -s)
          ..lineTo(-s, s)
          ..lineTo(s, s);
        canvas
          ..rotate(spark.angle)
          ..drawPath(z, line(_outline, 7))
          ..drawPath(z, line(const Color(0xFFFFFFFF), 3.6));
      case SparkKind.sweat:
        final drop = Path()
          ..moveTo(0, -8)
          ..cubicTo(6, 0, 5, 6, 0, 6)
          ..cubicTo(-5, 6, -6, 0, 0, -8)
          ..close();
        canvas
          ..drawPath(drop, line(_outline, 3))
          ..drawPath(drop, fill(const Color(0xFF7DD3FC)));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(MovingCharacterPainter old) => old.motion != motion;
}
