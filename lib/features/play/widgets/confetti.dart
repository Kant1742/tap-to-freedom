import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// A one-shot burst of colourful confetti from the centre, falling with
/// gravity. Plays once when built and then stays invisible.
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({this.pieces = 40, this.power = 1, super.key});

  final int pieces;

  /// How far the pieces fly, relative to the widget's size.
  final double power;

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..forward();
  late final List<_Piece> _pieces = _Piece.burst(widget.pieces);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _ConfettiPainter(_pieces, _controller, widget.power),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _Piece {
  _Piece(this.angle, this.speed, this.spin, this.color, this.size);

  final double angle;
  final double speed;
  final double spin;
  final Color color;
  final double size;

  static const List<Color> _colors = [
    Color(0xFFF43F5E),
    Color(0xFFF59E0B),
    Color(0xFF22C55E),
    Color(0xFF3B82F6),
    Color(0xFFA855F7),
    Color(0xFF06B6D4),
  ];

  static List<_Piece> burst(int count) {
    final random = Random();
    return [
      for (var i = 0; i < count; i++)
        _Piece(
          // Mostly upwards, fanning out to both sides.
          -pi / 2 + (random.nextDouble() - 0.5) * pi * 0.9,
          0.6 + random.nextDouble() * 0.6,
          (random.nextDouble() - 0.5) * 12,
          _colors[i % _colors.length],
          5 + random.nextDouble() * 5,
        ),
    ];
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.pieces, this.progress, this.power)
    : super(repaint: progress);

  final List<_Piece> pieces;
  final Animation<double> progress;
  final double power;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t == 0 || t == 1) return;
    final origin = size.center(Offset.zero);
    final reach = size.shortestSide * power;
    final paint = Paint();
    for (final p in pieces) {
      final distance = reach * p.speed * t;
      final gravity = reach * 0.9 * t * t;
      final position =
          origin +
          Offset(cos(p.angle) * distance, sin(p.angle) * distance + gravity);
      paint.color = p.color.withValues(alpha: (1 - t).clamp(0, 1));
      canvas
        ..save()
        ..translate(position.dx, position.dy)
        ..rotate(p.spin * t)
        ..drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: p.size,
            height: p.size * 0.6,
          ),
          paint,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}
