import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/place.dart';

/// How the work place looks in one career role.
@immutable
class _Office {
  const _Office({
    required this.wall,
    required this.floor,
    required this.sky,
    required this.trim,
    required this.windowWidth,
    required this.windowHeight,
    this.panes = 2,
    this.city = 0,
    this.lit = false,
  });

  final Color wall;
  final Color floor;

  /// Sky colors, top and bottom.
  final (Color, Color) sky;
  final Color trim;

  /// Window size as a share of the scene.
  final double windowWidth;
  final double windowHeight;
  final int panes;

  /// Height of the city outside, as a share of the window; 0 for none.
  final double city;

  /// Whether it is dark outside and the lights are on.
  final bool lit;
}

/// From a basement to the top floor, one place for each role.
const List<_Office> _offices = [
  _Office(
    wall: Color(0xFFE7DCCB),
    floor: Color(0xFFCDBFA8),
    sky: (Color(0xFFBFE3F5), Color(0xFFE6F5FB)),
    trim: Color(0xFFB59F80),
    windowWidth: 0.26,
    windowHeight: 0.2,
  ),
  _Office(
    wall: Color(0xFFDCEBF5),
    floor: Color(0xFFBCCAD6),
    sky: (Color(0xFF9AD5F5), Color(0xFFDDF3FD)),
    trim: Color(0xFFFFFFFF),
    windowWidth: 0.36,
    windowHeight: 0.36,
    city: 0.25,
  ),
  _Office(
    wall: Color(0xFFDFF1E6),
    floor: Color(0xFFD9BF9A),
    sky: (Color(0xFF7CC8F2), Color(0xFFD5F0FC)),
    trim: Color(0xFFFFFFFF),
    windowWidth: 0.5,
    windowHeight: 0.44,
    panes: 3,
    city: 0.4,
  ),
  _Office(
    wall: Color(0xFFEFE3D6),
    floor: Color(0xFFB98F66),
    sky: (Color(0xFF8CC4F0), Color(0xFFFCE9CF)),
    trim: Color(0xFF8A5F3C),
    windowWidth: 0.56,
    windowHeight: 0.5,
    panes: 3,
    city: 0.5,
  ),
  _Office(
    wall: Color(0xFFE3D3C1),
    floor: Color(0xFF8E6A4B),
    sky: (Color(0xFFF7A66B), Color(0xFFFFE0AE)),
    trim: Color(0xFF6B4528),
    windowWidth: 0.7,
    windowHeight: 0.56,
    panes: 4,
    city: 0.55,
  ),
  _Office(
    wall: Color(0xFFD5D3E8),
    floor: Color(0xFF7C7A99),
    sky: (Color(0xFF6E5AA8), Color(0xFFF6A5A0)),
    trim: Color(0xFF3F3D5C),
    windowWidth: 0.86,
    windowHeight: 0.64,
    panes: 5,
    city: 0.5,
    lit: true,
  ),
  _Office(
    wall: Color(0xFFD9CFB4),
    floor: Color(0xFF57503F),
    sky: (Color(0xFF14213D), Color(0xFF3B4F86)),
    trim: Color(0xFFD4A017),
    windowWidth: 1,
    windowHeight: 0.72,
    panes: 6,
    city: 0.42,
    lit: true,
  ),
];

Paint _fill(Color color) => Paint()..color = color;

void _box(
  Canvas canvas,
  double left,
  double top,
  double width,
  double height,
  Color color, [
  double radius = 0,
]) => canvas.drawRRect(
  RRect.fromRectAndRadius(
    Rect.fromLTWH(left, top, width, height),
    Radius.circular(radius),
  ),
  _fill(color),
);

/// What there is to see from place [id], inside [r]: the sky is already
/// there. [night] turns the lights on.
void _view(Canvas canvas, String id, Rect r, {bool night = false}) {
  Color shade(Color c) => night ? Color.lerp(c, Colors.black, 0.55)! : c;
  final w = r.width;
  final h = r.height;
  switch (id) {
    case cityPlaceId:
      // Two rows of towers, one of them very tall.
      final random = Random(12);
      for (final (row, color) in const [
        (0, Color(0xFF93A8C4)),
        (1, Color(0xFF4C6284)),
      ]) {
        var x = r.left - 4;
        while (x < r.right) {
          final width = 13 + random.nextDouble() * 12;
          final tall = row == 0
              ? 0.55 + random.nextDouble() * 0.35
              : 0.28 + random.nextDouble() * 0.38;
          final top = r.bottom - h * tall;
          _box(canvas, x, top, width - 2, h * tall, shade(color));
          if (row == 0 && random.nextDouble() < 0.4) {
            _box(canvas, x + width / 2 - 2, top - 7, 2, 7, shade(color));
          }
          for (var y = top + 4; y < r.bottom - 3; y += 6) {
            for (var wx = x + 3; wx < x + width - 5; wx += 5) {
              if (random.nextDouble() < 0.4) continue;
              _box(
                canvas,
                wx,
                y,
                2.2,
                3,
                night ? const Color(0xFFFFE08A) : Colors.white54,
              );
            }
          }
          x += width;
        }
      }
    case abroadPlaceId:
      // The sea, a sail and a palm on the beach.
      final sea = r.top + h * 0.58;
      if (!night) {
        canvas.drawCircle(
          Offset(r.left + w * 0.8, r.top + h * 0.24),
          h * 0.11,
          _fill(const Color(0xFFFDE047)),
        );
      }
      _box(canvas, r.left, sea, w, h, shade(const Color(0xFF1FA2C4)));
      for (final (x, y) in const [(0.4, 0.68), (0.62, 0.78), (0.85, 0.66)]) {
        _box(
          canvas,
          r.left + w * x,
          r.top + h * y,
          w * 0.07,
          1.5,
          Colors.white54,
          1,
        );
      }
      final boat = Offset(r.left + w * 0.68, sea + 3);
      canvas.drawPath(
        Path()
          ..moveTo(boat.dx, boat.dy - h * 0.26)
          ..lineTo(boat.dx + h * 0.15, boat.dy - 3)
          ..lineTo(boat.dx, boat.dy - 3)
          ..close(),
        _fill(shade(Colors.white)),
      );
      _box(
        canvas,
        boat.dx - h * 0.08,
        boat.dy - 3,
        h * 0.24,
        4,
        shade(const Color(0xFFDC2626)),
        2,
      );
      final sand = shade(const Color(0xFFF3D9A0));
      canvas.drawOval(
        Rect.fromLTRB(
          r.left - w * 0.3,
          r.top + h * 0.78,
          r.left + w * 0.5,
          r.bottom + h * 0.3,
        ),
        _fill(sand),
      );
      final foot = Offset(r.left + w * 0.14, r.top + h * 0.86);
      final top = Offset(r.left + w * 0.19, r.top + h * 0.34);
      canvas.drawLine(
        foot,
        top,
        Paint()
          ..color = shade(const Color(0xFF8B5E3C))
          ..strokeWidth = max(3, h * 0.045)
          ..strokeCap = StrokeCap.round,
      );
      for (final angle in const [-2.9, -2.2, -0.9, -0.25, 0.35, 2.8]) {
        canvas
          ..save()
          ..translate(top.dx, top.dy)
          ..rotate(angle)
          ..drawOval(
            Rect.fromLTWH(0, -h * 0.035, h * 0.27, h * 0.08),
            _fill(shade(const Color(0xFF2F9E5B))),
          )
          ..restore();
      }
    case familyPlaceId:
      // Hills, trees and the house you grew up in.
      for (final (x, y, size, color) in const [
        (0.15, 0.62, 0.9, Color(0xFFA7D98B)),
        (0.85, 0.58, 1.0, Color(0xFF8CCB78)),
        (0.5, 0.74, 1.3, Color(0xFF6FB862)),
      ]) {
        canvas.drawOval(
          Rect.fromLTWH(
            r.left + w * (x - size / 2),
            r.top + h * y,
            w * size,
            h * 0.9,
          ),
          _fill(shade(color)),
        );
      }
      for (final (x, y) in const [(0.1, 0.72), (0.2, 0.78), (0.92, 0.7)]) {
        final tree = Offset(r.left + w * x, r.top + h * y);
        _box(
          canvas,
          tree.dx - 1.5,
          tree.dy,
          3,
          h * 0.12,
          shade(const Color(0xFF7C4A2D)),
        );
        canvas.drawCircle(
          tree - Offset(0, h * 0.04),
          h * 0.1,
          _fill(shade(const Color(0xFF2F8F4E))),
        );
      }
      final house = Offset(r.left + w * 0.72, r.top + h * 0.86);
      final side = h * 0.3;
      _box(
        canvas,
        house.dx - side * 0.6,
        house.dy - side * 0.75,
        side * 1.2,
        side * 0.75,
        shade(const Color(0xFFFFF7ED)),
      );
      canvas.drawPath(
        Path()
          ..moveTo(house.dx - side * 0.75, house.dy - side * 0.72)
          ..lineTo(house.dx, house.dy - side * 1.25)
          ..lineTo(house.dx + side * 0.75, house.dy - side * 0.72)
          ..close(),
        _fill(shade(const Color(0xFFDC6B4A))),
      );
      _box(
        canvas,
        house.dx - side * 0.12,
        house.dy - side * 0.45,
        side * 0.24,
        side * 0.45,
        shade(const Color(0xFF7C4A2D)),
      );
      _box(
        canvas,
        house.dx + side * 0.22,
        house.dy - side * 0.5,
        side * 0.22,
        side * 0.2,
        night ? const Color(0xFFFFE08A) : const Color(0xFF93D5F5),
      );
  }
}

/// The view from place [id], as a picture.
class PlaceView extends StatelessWidget {
  const PlaceView(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(size: Size.infinite, painter: _PlacePainter(id)),
  );
}

class _PlacePainter extends CustomPainter {
  _PlacePainter(this.id);

  final String id;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas
      ..clipRect(rect)
      ..drawRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF7CC8F2), Color(0xFFE3F5FD)],
          ).createShader(rect),
      );
    _view(canvas, id, rect);
  }

  @override
  bool shouldRepaint(_PlacePainter old) => old.id != id;
}

/// A simple person, [height] tall, with feet at [feet].
void _person(
  Canvas canvas,
  Offset feet,
  double height,
  Color clothes, {
  Color hair = const Color(0xFF4A2F22),
  Color skin = const Color(0xFFFFC79C),
}) {
  const ink = Color(0xFF2B1B2C);
  final line = height * 0.045;
  final outline = Paint()
    ..color = ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = line;
  final head = height * 0.21;
  final center = feet - Offset(0, height - head);
  final body = RRect.fromRectAndCorners(
    Rect.fromLTWH(
      feet.dx - height * 0.22,
      feet.dy - height * 0.6,
      height * 0.44,
      height * 0.6,
    ),
    topLeft: Radius.circular(height * 0.17),
    topRight: Radius.circular(height * 0.17),
    bottomLeft: Radius.circular(height * 0.06),
    bottomRight: Radius.circular(height * 0.06),
  );
  canvas
    ..drawRRect(body, outline)
    ..drawRRect(body, _fill(clothes))
    ..save()
    ..clipRRect(body)
    // The side away from the light.
    ..drawRect(
      Rect.fromLTRB(feet.dx + height * 0.1, body.top, body.right, body.bottom),
      _fill(Color.lerp(clothes, const Color(0xFF241345), 0.22)!),
    )
    ..restore();
  for (final side in const [-1, 1]) {
    final ear = center + Offset(side * head * 0.98, head * 0.2);
    canvas
      ..drawCircle(ear, head * 0.2, outline)
      ..drawCircle(ear, head * 0.2, _fill(skin));
  }
  final face = Rect.fromCenter(
    center: center + Offset(0, head * 0.08),
    width: head * 1.96,
    height: head * 2,
  );
  final fringe = Path()
    ..moveTo(face.left - head * 0.06, center.dy + head * 0.12)
    ..cubicTo(
      face.left - head * 0.2,
      center.dy - head * 1.5,
      face.right + head * 0.2,
      center.dy - head * 1.5,
      face.right + head * 0.06,
      center.dy + head * 0.12,
    )
    ..quadraticBezierTo(
      center.dx + head * 0.8,
      center.dy - head * 0.4,
      center.dx + head * 0.35,
      center.dy - head * 0.46,
    )
    ..quadraticBezierTo(
      center.dx - head * 0.5,
      center.dy - head * 0.3,
      face.left - head * 0.06,
      center.dy + head * 0.12,
    )
    ..close();
  canvas
    ..drawOval(face, outline)
    ..drawOval(face, _fill(skin))
    ..drawPath(fringe, outline..strokeJoin = StrokeJoin.round)
    ..drawPath(fringe, _fill(hair));
  for (final side in const [-1, 1]) {
    canvas.drawOval(
      Rect.fromCenter(
        center: center + Offset(side * head * 0.38, head * 0.24),
        width: head * 0.24,
        height: head * 0.34,
      ),
      _fill(ink),
    );
  }
  canvas.drawArc(
    Rect.fromCenter(
      center: center + Offset(0, head * 0.52),
      width: head * 0.5,
      height: head * 0.34,
    ),
    0.3,
    pi - 0.6,
    false,
    Paint()
      ..color = const Color(0xFF8C3B34)
      ..style = PaintingStyle.stroke
      ..strokeWidth = line * 0.7
      ..strokeCap = StrokeCap.round,
  );
}

void _plant(Canvas canvas, Offset base, double size) {
  final leaf = _fill(const Color(0xFF3FA66B));
  for (final angle in const [-0.6, -0.2, 0.25, 0.65]) {
    canvas
      ..save()
      ..translate(base.dx, base.dy - size * 0.35)
      ..rotate(angle)
      ..drawOval(
        Rect.fromCenter(
          center: Offset(0, -size * 0.32),
          width: size * 0.2,
          height: size * 0.62,
        ),
        leaf,
      )
      ..restore();
  }
  _box(
    canvas,
    base.dx - size * 0.18,
    base.dy - size * 0.38,
    size * 0.36,
    size * 0.38,
    const Color(0xFFD97745),
    size * 0.06,
  );
}

/// A swivel chair turned towards the player, with its wheels at [base].
void _officeChair(Canvas canvas, Offset base) {
  const cloth = Color(0xFF7C3AED);
  const clothDark = Color(0xFF5B21B6);
  const metal = Color(0xFF334155);
  final x = base.dx;
  final y = base.dy;
  final leg = Paint()
    ..color = metal
    ..strokeWidth = 4
    ..strokeCap = StrokeCap.round;
  canvas
    ..drawLine(Offset(x, y - 26), Offset(x, y - 8), leg)
    ..drawLine(Offset(x - 16, y - 4), Offset(x, y - 9), leg)
    ..drawLine(Offset(x + 16, y - 4), Offset(x, y - 9), leg);
  for (final dx in const [-16.0, 0.0, 16.0]) {
    canvas.drawCircle(Offset(x + dx, y - 2.5), 3.5, _fill(metal));
  }
  _box(canvas, x - 19, y - 80, 38, 48, clothDark, 12);
  _box(canvas, x - 19, y - 80, 34, 46, cloth, 12);
  _box(canvas, x - 23, y - 36, 46, 12, clothDark, 6);
  _box(canvas, x - 23, y - 36, 46, 8, cloth, 4);
}

void _desk(Canvas canvas, double left, double top, double width, double floor) {
  const wood = Color(0xFFA9774A);
  const leg = Color(0xFF7D5432);
  _box(canvas, left + width * 0.06, top, 4, floor - top, leg);
  _box(canvas, left + width * 0.94 - 4, top, 4, floor - top, leg);
  _box(canvas, left, top, width, 6, wood, 3);
}

/// The work place behind the character. It changes with the career role,
/// fills with the things the player bought, and gets a team.
class WorkScene extends StatelessWidget {
  const WorkScene({
    required this.roleIndex,
    required this.items,
    required this.team,
    required this.floorInset,
    this.place,
    this.asleep = false,
    super.key,
  });

  final int roleIndex;

  /// One-time items owned, by id.
  final Set<String> items;

  /// Team members owned.
  final int team;

  /// Where the character stands, measured from the bottom.
  final double floorInset;

  /// Where the player lives, by id; null before they choose.
  final String? place;

  /// Lights off while the player sleeps.
  final bool asleep;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      key: Key('scene-$roleIndex'),
      size: Size.infinite,
      painter: _WorkPainter(
        roleIndex: roleIndex,
        items: items,
        team: team,
        floorInset: floorInset,
        place: place,
        dim: asleep
            ? 0.6
            : Theme.of(context).brightness == Brightness.dark
            ? 0.5
            : 0,
      ),
    ),
  );
}

class _WorkPainter extends CustomPainter {
  _WorkPainter({
    required this.roleIndex,
    required this.items,
    required this.team,
    required this.floorInset,
    required this.place,
    required this.dim,
  });

  final int roleIndex;
  final Set<String> items;
  final int team;
  final double floorInset;
  final String? place;
  final double dim;

  static const List<Color> _shirts = [
    Color(0xFFF59E0B),
    Color(0xFF0EA5E9),
    Color(0xFFEC4899),
    Color(0xFF10B981),
    Color(0xFF8B5CF6),
    Color(0xFF64748B),
  ];
  static const List<Color> _hairs = [
    Color(0xFF2B2B2B),
    Color(0xFFB45309),
    Color(0xFF4A2F22),
    Color(0xFFD6B370),
    Color(0xFF7F1D1D),
    Color(0xFF9CA3AF),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final office = _offices[roleIndex.clamp(0, _offices.length - 1)];
    final w = size.width;
    final horizon = size.height - floorInset;
    canvas.clipRect(Offset.zero & size);
    _box(canvas, 0, 0, w, horizon, office.wall);
    _box(canvas, 0, horizon, w, size.height - horizon, office.floor);
    _window(canvas, office, w, horizon);
    _box(
      canvas,
      0,
      horizon - 5,
      w,
      5,
      Color.lerp(office.floor, Colors.black, 0.15)!,
    );
    _props(canvas, w, horizon);
    _team(canvas, w, horizon);
    _items(canvas, w, horizon);
    if (dim > 0) {
      canvas.drawRect(
        Offset.zero & size,
        _fill(const Color(0xFF0B1220).withValues(alpha: dim)),
      );
    }
  }

  void _window(Canvas canvas, _Office o, double w, double horizon) {
    // A place of your own choice deserves a window to see it through.
    final width = place == null ? o.windowWidth : max(o.windowWidth, 0.46);
    final height =
        horizon * (place == null ? o.windowHeight : max(o.windowHeight, 0.46));
    final rect = Rect.fromLTWH(
      w * (1 - width) / 2,
      horizon * (roleIndex == 0 ? 0.08 : 0.1),
      w * width,
      height,
    );
    canvas
      ..drawRect(rect.inflate(4), _fill(o.trim))
      ..drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [o.sky.$1, o.sky.$2],
          ).createShader(rect),
      )
      ..save()
      ..clipRect(rect);
    if (roleIndex == 6) {
      canvas.drawCircle(
        rect.topLeft + Offset(rect.width * 0.8, rect.height * 0.25),
        12,
        _fill(const Color(0xFFFFF4CC)),
      );
      final stars = Random(4);
      for (var i = 0; i < 30; i++) {
        canvas.drawCircle(
          rect.topLeft +
              Offset(
                stars.nextDouble() * rect.width,
                stars.nextDouble() * rect.height * 0.5,
              ),
          0.9,
          _fill(Colors.white70),
        );
      }
    } else if (roleIndex >= 1 && roleIndex <= 3) {
      for (final (x, y) in const [(0.2, 0.25), (0.65, 0.4)]) {
        final c = rect.topLeft + Offset(rect.width * x, rect.height * y);
        for (final (dx, r) in const [(-9.0, 6.0), (0.0, 9.0), (10.0, 6.0)]) {
          canvas.drawCircle(c + Offset(dx, 0), r, _fill(Colors.white70));
        }
      }
    }
    if (place case final id?) {
      _view(canvas, id, rect, night: o.lit);
    } else if (o.city > 0) {
      _city(canvas, o, rect);
    }
    canvas.restore();
    for (var i = 1; i < o.panes; i++) {
      _box(
        canvas,
        rect.left + rect.width * i / o.panes - 1.5,
        rect.top,
        3,
        rect.height,
        o.trim,
      );
    }
  }

  void _city(Canvas canvas, _Office o, Rect window) {
    final random = Random(roleIndex * 31);
    final tower = Color.lerp(o.sky.$1, const Color(0xFF1E293B), 0.45)!;
    var x = window.left;
    while (x < window.right) {
      final width = 14 + random.nextDouble() * 18;
      final height = window.height * o.city * (0.4 + random.nextDouble() * 0.6);
      final top = window.bottom - height;
      _box(canvas, x, top, width - 2, height, tower);
      for (var wy = top + 4; wy < window.bottom - 4; wy += 7) {
        for (var wx = x + 3; wx < x + width - 6; wx += 6) {
          if (random.nextDouble() < 0.45) continue;
          _box(
            canvas,
            wx,
            wy,
            2.5,
            3.5,
            o.lit ? const Color(0xFFFFE08A) : Colors.white38,
          );
        }
      }
      x += width;
    }
  }

  void _props(Canvas canvas, double w, double horizon) {
    switch (roleIndex) {
      case 0:
        // Pipes and moving boxes in a basement.
        _box(canvas, 0, 6, w, 5, const Color(0xFFB08D6E));
        _box(canvas, w * 0.06, 6, 5, horizon * 0.5, const Color(0xFFB08D6E));
        for (final (x, y, s) in const [
          (0.05, 0.0, 34.0),
          (0.16, 0.0, 28.0),
          (0.08, 34.0, 26.0),
        ]) {
          _box(
            canvas,
            w * x,
            horizon - y - s,
            s,
            s,
            const Color(0xFFC79A63),
            2,
          );
          _box(
            canvas,
            w * x,
            horizon - y - s * 0.6,
            s,
            3,
            const Color(0xFFE6CFA4),
          );
        }
      case 1:
        // A whiteboard full of notes, and a plant.
        final top = horizon * 0.14;
        _box(canvas, w * 0.03, top, w * 0.2, horizon * 0.34, Colors.white, 3);
        const notes = [
          Color(0xFFFDE047),
          Color(0xFFF9A8D4),
          Color(0xFF86EFAC),
          Color(0xFF93C5FD),
        ];
        for (var i = 0; i < 6; i++) {
          _box(
            canvas,
            w * (0.05 + 0.055 * (i % 3)),
            top + horizon * (0.05 + 0.14 * (i ~/ 3)),
            w * 0.04,
            w * 0.04,
            notes[i % 4],
          );
        }
        _plant(canvas, Offset(w * 0.94, horizon), 46);
      case 2:
        _plant(canvas, Offset(w * 0.05, horizon), 54);
        _lamp(canvas, w * 0.95, horizon, const Color(0xFFF59E0B));
      case 3:
        _shelf(canvas, w * 0.02, horizon, w * 0.17);
        _plant(canvas, Offset(w * 0.94, horizon), 60);
      case 4:
        _shelf(canvas, 0, horizon, w * 0.13);
        _lamp(canvas, w * 0.95, horizon, const Color(0xFFB45309));
      case 5:
        _plant(canvas, Offset(w * 0.05, horizon), 72);
        _plant(canvas, Offset(w * 0.95, horizon), 72);
      default:
        // A gold statue and a very tall plant.
        _box(
          canvas,
          w * 0.03,
          horizon - 26,
          26,
          26,
          const Color(0xFFF8FAFC),
          2,
        );
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.03 + 13, horizon - 66)
            ..lineTo(w * 0.03 + 22, horizon - 26)
            ..lineTo(w * 0.03 + 4, horizon - 26)
            ..close(),
          _fill(const Color(0xFFF5B301)),
        );
        _plant(canvas, Offset(w * 0.95, horizon), 84);
    }
  }

  void _lamp(Canvas canvas, double x, double horizon, Color shade) {
    _box(canvas, x - 1.5, horizon - 78, 3, 78, const Color(0xFF6B7280));
    _box(canvas, x - 10, horizon - 3, 20, 3, const Color(0xFF6B7280), 1);
    canvas.drawPath(
      Path()
        ..moveTo(x - 8, horizon - 94)
        ..lineTo(x + 8, horizon - 94)
        ..lineTo(x + 15, horizon - 72)
        ..lineTo(x - 15, horizon - 72)
        ..close(),
      _fill(shade),
    );
  }

  void _shelf(Canvas canvas, double left, double horizon, double width) {
    final height = min(horizon * 0.72, 130.0);
    final top = horizon - height;
    _box(canvas, left, top, width, height, const Color(0xFF7A5233), 2);
    final random = Random(9);
    for (var row = 0; row < 3; row++) {
      final y = top + 5 + row * (height - 5) / 3;
      final h = (height - 5) / 3 - 5;
      _box(canvas, left + 4, y, width - 8, h, const Color(0xFF5B3B22));
      var x = left + 6;
      while (x < left + width - 10) {
        final book = h * (0.6 + random.nextDouble() * 0.35);
        _box(
          canvas,
          x,
          y + h - book,
          4,
          book,
          _shirts[random.nextInt(_shirts.length)],
        );
        x += 5.5;
      }
    }
  }

  /// Colleagues at their desks, left and right of the player.
  void _team(Canvas canvas, double w, double horizon) {
    const spots = [0.2, 0.8, 0.09, 0.91, 0.29, 0.71];
    for (var i = min(team, spots.length) - 1; i >= 0; i--) {
      final x = w * spots[i];
      _person(
        canvas,
        Offset(x, horizon),
        52,
        _shirts[i],
        hair: _hairs[i],
        skin: i.isEven ? const Color(0xFFF2C094) : const Color(0xFFB57B4F),
      );
      _desk(canvas, x - 20, horizon - 18, 40, horizon + 4);
      _box(canvas, x - 9, horizon - 30, 18, 12, const Color(0xFF334155), 2);
    }
  }

  /// What was bought for work, around the player.
  void _items(Canvas canvas, double w, double horizon) {
    final center = w / 2;
    if (items.contains('chair')) {
      _officeChair(canvas, Offset(center - 78, horizon + 16));
    }
    if (items.contains('internet')) {
      final c = Offset(center + 74, 26);
      for (final r in const [6.0, 12.0, 18.0]) {
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: r),
          -pi * 0.75,
          pi / 2,
          false,
          Paint()
            ..color = const Color(0xFF22C55E)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round,
        );
      }
      canvas.drawCircle(c, 2.5, _fill(const Color(0xFF22C55E)));
    }
    if (!items.contains('laptop') && !items.contains('headphones')) return;
    // A side table in front of the team.
    final left = center + 52;
    final top = horizon - 14;
    _desk(canvas, left, top, 58, horizon + 22);
    if (items.contains('laptop')) {
      _box(canvas, left + 6, top - 21, 28, 19, const Color(0xFF475569), 2);
      _box(canvas, left + 8, top - 19, 24, 15, const Color(0xFF7DD3FC), 1);
      _box(canvas, left + 3, top - 3, 34, 3, const Color(0xFF94A3B8), 1);
    }
    if (items.contains('headphones')) {
      final c = Offset(left + 47, top - 6);
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: 7),
        pi,
        pi,
        false,
        Paint()
          ..color = const Color(0xFFDB2777)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
      _box(canvas, c.dx - 9, c.dy - 2, 5, 8, const Color(0xFFDB2777), 2);
      _box(canvas, c.dx + 4, c.dy - 2, 5, 8, const Color(0xFFDB2777), 2);
    }
  }

  @override
  bool shouldRepaint(_WorkPainter old) =>
      old.roleIndex != roleIndex ||
      old.team != team ||
      old.floorInset != floorInset ||
      old.place != place ||
      old.dim != dim ||
      !setEquals(old.items, items);
}

/// The player's home on the Life tab: the housing they chose, who lives
/// there, and some of the dreams they bought.
class HomeScene extends StatelessWidget {
  const HomeScene({
    required this.housingId,
    required this.partner,
    required this.kids,
    required this.cat,
    required this.dreams,
    this.place,
    super.key,
  });

  final String housingId;
  final bool partner;

  /// Whether children live at home.
  final bool kids;
  final bool cat;

  /// Dreams owned, by id.
  final Set<String> dreams;

  /// Where the player lives, by id; null before they choose.
  final String? place;

  static const double height = 116;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: SizedBox(
      height: height,
      width: double.infinity,
      child: RepaintBoundary(
        child: CustomPaint(
          key: Key('home-$housingId'),
          painter: _HomePainter(
            housingId: housingId,
            partner: partner,
            kids: kids,
            cat: cat,
            dreams: dreams,
            place: place,
            dim: Theme.of(context).brightness == Brightness.dark ? 0.35 : 0,
          ),
        ),
      ),
    ),
  );
}

class _HomePainter extends CustomPainter {
  _HomePainter({
    required this.housingId,
    required this.partner,
    required this.kids,
    required this.cat,
    required this.dreams,
    required this.place,
    required this.dim,
  });

  final String housingId;
  final bool partner;
  final bool kids;
  final bool cat;
  final Set<String> dreams;
  final String? place;
  final double dim;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final ground = size.height - 24;
    final (wall, floor) = switch (housingId) {
      'couch' => (const Color(0xFFE5DACA), const Color(0xFFB9A588)),
      'shared_room' => (const Color(0xFFDDE7F0), const Color(0xFFB7BFC9)),
      'studio' => (const Color(0xFFFBE8DA), const Color(0xFFD3A87C)),
      'flat' => (const Color(0xFFDDF0E8), const Color(0xFFC49A6C)),
      _ => (const Color(0xFFBFE6FB), const Color(0xFF7CC47F)),
    };
    _box(canvas, 0, 0, w, ground, wall);
    _box(canvas, 0, ground, w, 24, floor);
    if (housingId == 'house') {
      _house(canvas, w, ground);
    } else {
      _room(canvas, w, ground);
    }
    _dreams(canvas, w, ground);

    // The player and the family.
    var x = w * 0.56;
    _person(canvas, Offset(x, ground + 10), 54, const Color(0xFF14B8A6));
    if (partner) {
      x += 30;
      _person(
        canvas,
        Offset(x, ground + 10),
        51,
        const Color(0xFFF472B6),
        hair: const Color(0xFF9A3412),
      );
    }
    if (kids) {
      x += 24;
      _person(
        canvas,
        Offset(x, ground + 11),
        33,
        const Color(0xFFFBBF24),
        hair: const Color(0xFF7C4A2D),
      );
    }
    if (cat) _cat(canvas, Offset(w * 0.56 - 32, ground + 12));
    if (dim > 0) {
      canvas.drawRect(
        Offset.zero & size,
        _fill(const Color(0xFF0B1220).withValues(alpha: dim)),
      );
    }
  }

  void _room(Canvas canvas, double w, double ground) {
    // Better homes have bigger windows and more furniture.
    final (left, width) = switch (housingId) {
      'couch' => (w * 0.42, 34.0),
      'shared_room' => (w * 0.42, 46.0),
      'studio' => (w * 0.36, 70.0),
      _ => (w * 0.34, 120.0),
    };
    _box(canvas, left - 3, 11, width + 6, 42, Colors.white, 2);
    _box(canvas, left, 14, width, 36, const Color(0xFFA5DCF7));
    if (place case final id?) {
      final pane = Rect.fromLTWH(left, 14, width, 36);
      canvas
        ..save()
        ..clipRect(pane);
      _view(canvas, id, pane);
      canvas.restore();
    }
    _box(canvas, left + width / 2 - 1.5, 14, 3, 36, Colors.white);

    if (housingId == 'shared_room') {
      // A bunk bed.
      const frame = Color(0xFF64748B);
      _box(canvas, 14, ground - 64, 4, 70, frame);
      _box(canvas, 88, ground - 64, 4, 70, frame);
      for (final (y, c) in [
        (ground - 48, const Color(0xFFF87171)),
        (ground - 10, const Color(0xFF60A5FA)),
      ]) {
        _box(canvas, 14, y, 78, 5, frame);
        _box(canvas, 18, y - 9, 70, 9, c, 4);
        _box(canvas, 20, y - 13, 16, 8, Colors.white, 3);
      }
      return;
    }
    final sofa = switch (housingId) {
      'couch' => const Color(0xFF9CA38F),
      'studio' => const Color(0xFFF59E0B),
      _ => const Color(0xFF6366F1),
    };
    final length = housingId == 'flat' ? 104.0 : 82.0;
    _box(canvas, 14, ground - 34, length, 34, sofa, 8);
    _box(
      canvas,
      10,
      ground - 16,
      length + 8,
      20,
      Color.lerp(sofa, Colors.black, 0.15)!,
      7,
    );
    if (housingId == 'couch') {
      // Your blanket and your suitcase.
      _box(canvas, 30, ground - 20, 40, 12, const Color(0xFFEF4444), 4);
      _box(canvas, 108, ground - 14, 26, 22, const Color(0xFF92400E), 3);
      _box(canvas, 117, ground - 18, 8, 4, const Color(0xFF78350F), 1);
    }
    if (housingId == 'flat') {
      _plant(canvas, Offset(w * 0.32, ground + 4), 50);
      _box(canvas, 34, 16, 34, 24, const Color(0xFFFDE68A), 2);
      canvas.drawCircle(
        const Offset(51, 28),
        7,
        _fill(const Color(0xFFF97316)),
      );
    }
  }

  void _house(Canvas canvas, double w, double ground) {
    canvas.drawCircle(Offset(w * 0.9, 20), 11, _fill(const Color(0xFFFDE047)));
    const left = 18.0;
    const width = 108.0;
    _box(canvas, left, ground - 50, width, 54, const Color(0xFFFFF7ED));
    canvas.drawPath(
      Path()
        ..moveTo(left - 8, ground - 48)
        ..lineTo(left + width / 2, ground - 86)
        ..lineTo(left + width + 8, ground - 48)
        ..close(),
      _fill(const Color(0xFFDC6B4A)),
    );
    _box(canvas, left + 45, ground - 28, 18, 32, const Color(0xFF7C4A2D), 2);
    for (final x in const [12.0, 74.0]) {
      _box(canvas, left + x, ground - 34, 22, 18, const Color(0xFF93D5F5), 2);
      _box(canvas, left + x + 10, ground - 34, 2, 18, Colors.white);
    }
    for (final (x, r) in const [(0.42, 11.0), (0.46, 14.0)]) {
      canvas.drawCircle(
        Offset(w * x, ground - 2),
        r,
        _fill(const Color(0xFF4CA35A)),
      );
    }
  }

  void _dreams(Canvas canvas, double w, double ground) {
    final line = Paint()
      ..color = const Color(0xFF334155)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    if (dreams.contains('car')) {
      final x = w - 74;
      final y = ground + 14;
      _box(canvas, x + 12, y - 28, 34, 16, const Color(0xFFFB7185), 7);
      _box(canvas, x + 16, y - 25, 26, 10, const Color(0xFFBAE6FD), 4);
      _box(canvas, x, y - 17, 62, 14, const Color(0xFFE11D48), 6);
      for (final dx in const [14.0, 47.0]) {
        canvas.drawCircle(
          Offset(x + dx, y - 3),
          6,
          _fill(const Color(0xFF1F2937)),
        );
      }
    } else if (dreams.contains('bike')) {
      final a = Offset(w - 54, ground + 4);
      final b = Offset(w - 24, ground + 4);
      canvas
        ..drawCircle(a, 9, line)
        ..drawCircle(b, 9, line)
        ..drawPath(
          Path()
            ..moveTo(a.dx, a.dy)
            ..lineTo(a.dx + 9, a.dy - 14)
            ..lineTo(b.dx - 5, b.dy - 15)
            ..lineTo(a.dx + 14, a.dy)
            ..close()
            ..moveTo(b.dx, b.dy)
            ..lineTo(b.dx - 7, b.dy - 20)
            ..lineTo(b.dx - 1, b.dy - 21),
          line..color = const Color(0xFF0891B2),
        );
    }
    if (dreams.contains('guitar')) {
      final c = Offset(w * 0.56 + 92, ground - 2);
      _box(canvas, c.dx - 1.5, c.dy - 36, 3, 30, const Color(0xFF78350F));
      canvas
        ..drawCircle(c, 9, _fill(const Color(0xFFD97706)))
        ..drawCircle(
          c - const Offset(0, 11),
          6.5,
          _fill(const Color(0xFFD97706)),
        )
        ..drawCircle(c - const Offset(0, 4), 3, _fill(const Color(0xFF451A03)));
    }
  }

  void _cat(Canvas canvas, Offset feet) {
    final fur = _fill(const Color(0xFF4B5563));
    final head = feet - const Offset(0, 17);
    canvas
      ..drawOval(
        Rect.fromCenter(
          center: feet - const Offset(0, 7),
          width: 15,
          height: 15,
        ),
        fur,
      )
      ..drawCircle(head, 6.5, fur);
    for (final side in const [-1.0, 1.0]) {
      canvas
        ..drawPath(
          Path()
            ..moveTo(head.dx + side * 6, head.dy - 11)
            ..lineTo(head.dx + side * 6.5, head.dy - 2)
            ..lineTo(head.dx + side * 1, head.dy - 6)
            ..close(),
          fur,
        )
        ..drawCircle(
          head + Offset(side * 2.5, 0),
          1.2,
          _fill(const Color(0xFFFDE047)),
        );
    }
  }

  @override
  bool shouldRepaint(_HomePainter old) =>
      old.housingId != housingId ||
      old.place != place ||
      old.partner != partner ||
      old.kids != kids ||
      old.cat != cat ||
      old.dim != dim ||
      !setEquals(old.dreams, dreams);
}
