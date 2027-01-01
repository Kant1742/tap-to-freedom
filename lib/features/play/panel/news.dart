import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/game_controller.dart';
import 'panel_row.dart';

const Color _darkGold = Color(0xFF5A3A00);

/// Something that waits for the player in a section of a tab, each in its
/// own color: green for money, gold for achievements.
enum News {
  gig(
    icon: Icons.attach_money_rounded,
    colors: [Color(0xFF16A34A), Color(0xFF15803D)],
    ink: Colors.white,
  ),
  achievement(
    icon: Icons.emoji_events_rounded,
    colors: [Color(0xFFFFD54A), Color(0xFFF5A301)],
    ink: _darkGold,
  );

  const News({required this.icon, required this.colors, required this.ink});

  final IconData icon;

  /// Top and bottom color of the mark and the bubble.
  final List<Color> colors;

  /// Color of the icon and the words on them.
  final Color ink;

  LinearGradient get gradient => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: colors,
  );
}

/// Whether a gig is ready, and how many achievements are new.
typedef Waiting = ({bool gig, int achievements});

final Provider<Waiting> waitingProvider = Provider((ref) {
  final engine = ref.watch(gameEngineProvider);
  return ref.watch(
    gameControllerProvider.select(
      (s) => (
        gig: engine.canDoGig(s),
        achievements: max(0, s.achievements.length - s.story.awardsSeen),
      ),
    ),
  );
});

/// What the player was just taken to, so it can light up. Null otherwise.
class SpotlightNotifier extends Notifier<News?> {
  @override
  News? build() => null;

  void on(News news) => state = news;

  void off() {
    if (state != null) state = null;
  }
}

final spotlightProvider = NotifierProvider<SpotlightNotifier, News?>(
  SpotlightNotifier.new,
);

/// The small round mark on a tab or section where something waits.
class NewsMark extends StatelessWidget {
  const NewsMark(this.news, {this.ring = false, super.key});

  final News news;

  /// Draws a ring in the color of the tab bar, for a mark over an icon.
  final bool ring;

  @override
  Widget build(BuildContext context) => Container(
    width: 20,
    height: 20,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      gradient: news.gradient,
      shape: BoxShape.circle,
      border: ring
          ? Border.all(color: panelCardColor(context), width: 2)
          : null,
    ),
    child: Icon(news.icon, size: 12, color: news.ink),
  );
}

/// Says what waits, with its tip on the tab it belongs to. A tap goes there.
class NewsBubble extends StatelessWidget {
  const NewsBubble({
    required this.news,
    required this.text,
    required this.tipInset,
    required this.fromRight,
    required this.onTap,
    super.key,
  });

  final News news;
  final String text;

  /// How far the middle of the tip is from the bubble's left side, or from
  /// its right side with [fromRight].
  final double tipInset;
  final bool fromRight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        // Room for a finger around the words.
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: fromRight
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(9, 7, 13, 7),
              decoration: BoxDecoration(
                gradient: news.gradient,
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(news.icon, size: 17, color: news.ink),
                  const SizedBox(width: 4),
                  Text(
                    text,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: news.ink,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.only(
                left: fromRight ? 0 : max(0, tipInset - 8),
                right: fromRight ? max(0, tipInset - 8) : 0,
              ),
              child: CustomPaint(
                size: const Size(16, 9),
                painter: _TipPainter(news.colors.last),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _TipPainter extends CustomPainter {
  const _TipPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close(),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_TipPainter old) => old.color != color;
}

/// Lights [child] up three times in the color of [news], to say "this one".
/// Does nothing while [news] is null.
class Spotlight extends StatefulWidget {
  const Spotlight({required this.news, required this.child, super.key});

  final News? news;
  final Widget child;

  @override
  State<Spotlight> createState() => _SpotlightState();
}

class _SpotlightState extends State<Spotlight>
    with SingleTickerProviderStateMixin {
  late final AnimationController _light = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2700),
  );

  @override
  void initState() {
    super.initState();
    if (widget.news != null) _light.forward();
  }

  @override
  void didUpdateWidget(Spotlight old) {
    super.didUpdateWidget(old);
    if (widget.news != null && old.news == null) _light.forward(from: 0);
  }

  @override
  void dispose() {
    _light.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = (widget.news ?? News.gig).colors.first;
    return AnimatedBuilder(
      animation: _light,
      builder: (context, child) {
        final glow = sin(_light.value * 3 * pi).abs();
        return DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.22 * glow),
            border: Border.all(color: color.withValues(alpha: glow), width: 3),
            borderRadius: BorderRadius.circular(18),
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
