import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../domain/money.dart';
import '../../../l10n/tr.dart';

/// A simple line chart of values in cents over game days, with the highest
/// and lowest value and the age at both ends. Green when it ended higher
/// than it started, red when lower.
class ValueChart extends StatelessWidget {
  const ValueChart({
    required this.points,
    required this.ageOnDay,
    this.height = 150,
    this.format = _money,
    super.key,
  });

  static String _money(int cents) => Money.cents(cents).formatCompact();

  /// How a value is written on the axis; money by default.
  final String Function(int value) format;

  /// (game day, value in cents), oldest first.
  final List<(int, int)> points;

  /// The player's age on a game day.
  final double Function(int day) ageOnDay;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final small = Theme.of(context).textTheme.labelSmall
        ?.copyWith(color: colors.outline);
    if (points.length < 2) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            tr('The graph starts after the first day.'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      );
    }
    final values = points.map((p) => p.$2);
    final high = values.reduce(max);
    final low = values.reduce(min);
    final up = points.last.$2 >= points.first.$2;
    String age(int day) => decimal(ageOnDay(day), 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(format(high), style: small),
        SizedBox(
          height: height,
          child: CustomPaint(
            painter: _LinePainter(
              points: points,
              high: high,
              low: low,
              color: up ? AppTheme.gain : AppTheme.loss,
              grid: colors.outlineVariant,
            ),
          ),
        ),
        Row(
          children: [
            Text(format(low), style: small),
            const Spacer(),
            Text(
              tr('age {from} to {to}', {
                'from': age(points.first.$1),
                'to': age(points.last.$1),
              }),
              style: small,
            ),
          ],
        ),
      ],
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.points,
    required this.high,
    required this.low,
    required this.color,
    required this.grid,
  });

  final List<(int, int)> points;
  final int high;
  final int low;
  final Color color;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    final first = points.first.$1;
    final span = max(1, points.last.$1 - first);
    final range = max(1, high - low);
    Offset at((int, int) p) => Offset(
      (p.$1 - first) / span * size.width,
      size.height - (p.$2 - low) / range * size.height,
    );

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final y = size.height * i / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // At most one point per pixel, so long games still draw quickly.
    final step = max(1, points.length ~/ max(1, size.width.round()));
    final line = Path()..moveTo(at(points.first).dx, at(points.first).dy);
    for (var i = step; i < points.length; i += step) {
      final o = at(points[i]);
      line.lineTo(o.dx, o.dy);
    }
    final last = at(points.last);
    line.lineTo(last.dx, last.dy);

    final fill = Path.from(line)
      ..lineTo(last.dx, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.25), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.points != points || old.color != color || old.grid != grid;
}
