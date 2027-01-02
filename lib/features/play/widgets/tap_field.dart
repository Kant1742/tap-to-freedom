import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../application/game_controller.dart';
import '../../../application/game_sounds.dart';
import '../../../application/settings.dart';
import '../../../application/tap_sound.dart';
import '../../../domain/scenario_rules.dart';
import '../work_feedback.dart';
import '../../../l10n/tr.dart';

/// Makes [child] a place to work, such as the whole top area with the money
/// tiles and the person: a tap anywhere on it earns money, except on a
/// [NotWork]. The +\$X amounts are
/// drawn by [WorkFloaters], placed over the whole screen.
///
/// Taps are read straight from the pointer, not through a gesture detector,
/// so every finger counts: tapping with two or more fingers at once, or
/// faster than a tap gesture can be recognized, never loses a tap. A finger
/// that moves further than a tap would is scrolling, and earns nothing.
class TapField extends ConsumerStatefulWidget {
  const TapField({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<TapField> createState() => _TapFieldState();
}

class _TapFieldState extends ConsumerState<TapField> {
  /// Where each finger that may become a tap went down.
  final Map<int, Offset> _downs = {};

  /// Fingers that went down on a button, which hears of them first.
  final Set<int> _onButtons = {};

  void _down(PointerDownEvent event) {
    if (_onButtons.remove(event.pointer)) return;
    _downs[event.pointer] = event.position;
  }

  void _move(PointerMoveEvent event) {
    final start = _downs[event.pointer];
    if (start != null && (event.position - start).distance > kTouchSlop) {
      _downs.remove(event.pointer);
    }
  }

  void _up(PointerUpEvent event) {
    if (_downs.remove(event.pointer) != null) work(ref, event.position);
  }

  void _cancel(PointerCancelEvent event) {
    _downs.remove(event.pointer);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      key: const Key('tap-field'),
      behavior: HitTestBehavior.opaque,
      onPointerDown: _down,
      onPointerMove: _move,
      onPointerUp: _up,
      onPointerCancel: _cancel,
      child: widget.child,
    );
  }
}

/// A button inside a [TapField]: a tap on it does its own thing and earns
/// nothing.
class NotWork extends StatelessWidget {
  const NotWork({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (event) => context
        .findAncestorStateOfType<_TapFieldState>()
        ?._onButtons
        .add(event.pointer),
    child: child,
  );
}

/// Vibrations closer together than this are skipped: the phone would merge
/// them anyway, and each one is a call into the system.
const Duration _minHapticGap = Duration(milliseconds: 60);
final Stopwatch _sinceHaptic = Stopwatch();

/// One tap of work at [globalPosition] on the screen: earns the tap rate,
/// floats a green +$X there (orange when tired), plays the tap sound and gives a light buzz.
void work(WidgetRef ref, Offset globalPosition) {
  final engine = ref.read(gameEngineProvider);
  final state = ref.read(gameControllerProvider);
  if (state.isOver) return;
  if (engine.isCalledUp(state)) {
    ref
        .read(workFeedbackProvider)
        .noWork(globalPosition, tr('Read the letter'));
    return;
  }
  if (engine.isNapping(state)) {
    ref.read(workFeedbackProvider).noWork(globalPosition, tr('Asleep'));
    return;
  }
  final earned = engine.tapPay(state);
  final tired = engine.isTired(state);
  ref.read(gameControllerProvider.notifier).click();
  ref.read(workFeedbackProvider).worked(globalPosition, earned, tired: tired);
  ref
      .read(gameSoundsProvider)
      .tap(ref.read(settingsProvider).tapSound ?? TapSound.original);
  if (!_sinceHaptic.isRunning || _sinceHaptic.elapsed >= _minHapticGap) {
    _sinceHaptic
      ..reset()
      ..start();
    ref.read(gameHapticsProvider).light();
  }
}

/// The floating amounts over the whole screen, at screen positions. Place it
/// over everything the player can work on.
class WorkFloaters extends StatelessWidget {
  const WorkFloaters({super.key});

  @override
  Widget build(BuildContext context) =>
      const IgnorePointer(child: RepaintBoundary(child: _Floaters()));
}

/// The green +$X amounts. They are drawn by one painter on one ticker, with
/// each text laid out once, so many quick taps cost little.
class _Floaters extends ConsumerStatefulWidget {
  const _Floaters();

  @override
  ConsumerState<_Floaters> createState() => _FloatersState();
}

class _FloatersState extends ConsumerState<_Floaters>
    with SingleTickerProviderStateMixin {
  static const Duration duration = Duration(milliseconds: 650);
  static const TextStyle _style = TextStyle(
    fontFamily: AppTheme.fontFamily,
    color: AppTheme.gain,
    fontSize: 24,
    fontWeight: FontWeight.w900,
  );

  /// Width of the white edge around the letters.
  static const double _edge = 2.5;

  static const TextStyle _tiredStyle = TextStyle(
    fontFamily: AppTheme.fontFamily,
    color: Color(0xFFF97316),
    fontSize: 22,
    fontWeight: FontWeight.w900,
  );

  late final WorkFeedback _feedback = ref.read(workFeedbackProvider);
  late final Ticker _ticker = createTicker(_tick);
  final ValueNotifier<int> _frame = ValueNotifier(0);
  final Map<int, Duration> _born = {};
  final Map<(String, bool), _Sprite> _sprites = {};
  Duration _now = Duration.zero;

  @override
  void initState() {
    super.initState();
    _feedback.addListener(_changed);
  }

  void _changed() {
    for (final f in _feedback.floaters) {
      _born.putIfAbsent(f.id, () => _now);
    }
    _born.removeWhere((id, _) => !_feedback.floaters.any((f) => f.id == id));
    if (_born.isNotEmpty && !_ticker.isActive) {
      _now = Duration.zero;
      _born.updateAll((_, _) => Duration.zero);
      _ticker.start();
    }
    _frame.value++;
  }

  void _tick(Duration elapsed) {
    _now = elapsed;
    final expired = [
      for (final e in _born.entries)
        if (elapsed - e.value >= duration) e.key,
    ];
    // Removing notifies [_changed], which forgets the expired ones.
    for (final id in expired) {
      _feedback.remove(id);
    }
    if (_born.isEmpty) _ticker.stop();
    _frame.value++;
  }

  /// The image of one amount, drawn once at the screen's sharpness.
  _Sprite _sprite(String text, {bool tired = false}) {
    final cached = _sprites[(text, tired)];
    if (cached != null) return cached;
    if (_sprites.length > 32) _clearSprites();
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final style = tired ? _tiredStyle : _style;
    TextPainter layOut(TextStyle style) => TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    final painter = layOut(style);
    // A white edge keeps the amount readable on every background.
    final edge = layOut(
      TextStyle(
        fontFamily: style.fontFamily,
        fontSize: style.fontSize,
        fontWeight: style.fontWeight,
        foreground: Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2 * _edge
          ..strokeJoin = StrokeJoin.round,
      ),
    );
    final size = painter.size + const Offset(2 * _edge, 2 * _edge);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(dpr);
    const inset = Offset(_edge, _edge);
    edge
      ..paint(canvas, inset)
      ..dispose();
    painter
      ..paint(canvas, inset)
      ..dispose();
    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      (size.width * dpr).ceil(),
      (size.height * dpr).ceil(),
    );
    picture.dispose();
    return _sprites[(text, tired)] = _Sprite(image, size);
  }

  void _clearSprites() {
    for (final sprite in _sprites.values) {
      sprite.image.dispose();
    }
    _sprites.clear();
  }

  @override
  void dispose() {
    _feedback.removeListener(_changed);
    _ticker.dispose();
    _frame.dispose();
    _clearSprites();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The +$X rises 5% of the screen height, as designed.
    final rise = MediaQuery.sizeOf(context).height * 0.05;
    return CustomPaint(
      size: Size.infinite,
      painter: _FloaterPainter(this, rise, repaint: _frame),
    );
  }
}

class _FloaterPainter extends CustomPainter {
  _FloaterPainter(this.owner, this.rise, {required super.repaint});

  final _FloatersState owner;
  final double rise;

  @override
  void paint(Canvas canvas, Size size) {
    // Taps are screen positions; in a wide browser window the game does not
    // start at the screen's corner.
    final box = owner.context.findRenderObject()! as RenderBox;
    for (final f in owner._feedback.floaters) {
      final born = owner._born[f.id];
      if (born == null) continue;
      final linear =
          ((owner._now - born).inMicroseconds /
                  _FloatersState.duration.inMicroseconds)
              .clamp(0.0, 1.0);
      final t = Curves.easeOutCubic.transform(linear);
      final alpha = 1 - t * t;
      if (alpha <= 0) continue;
      final note = f.note;
      final sprite = note != null
          ? owner._sprite(note, tired: true)
          : owner._sprite('+${f.amount.format()}', tired: f.tired);
      final size = sprite.size;
      final topLeft =
          box.globalToLocal(f.position) -
          Offset(size.width / 2, size.height / 2 + 20 + rise * t);
      // Pops in a little too big, then settles.
      final pop =
          0.55 + 0.45 * Curves.easeOutBack.transform(min(1, linear * 5));
      // Quick taps in one place fan out instead of covering each other.
      final center =
          topLeft +
          size.center(Offset.zero) +
          Offset((f.id * 7 % 5 - 2) * 7 * t, 0);
      // Fading through the paint's alpha needs no extra layer.
      canvas.drawImageRect(
        sprite.image,
        Offset.zero &
            Size(sprite.image.width.toDouble(), sprite.image.height.toDouble()),
        Rect.fromCenter(
          center: center,
          width: size.width * pop,
          height: size.height * pop,
        ),
        Paint()
          ..color = Color.fromRGBO(0, 0, 0, alpha)
          ..filterQuality = FilterQuality.medium,
      );
    }
  }

  @override
  bool shouldRepaint(_FloaterPainter oldDelegate) =>
      oldDelegate.rise != rise || oldDelegate.owner != owner;
}

class _Sprite {
  const _Sprite(this.image, this.size);

  final ui.Image image;
  final Size size;
}
