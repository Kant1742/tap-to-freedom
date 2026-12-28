import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/game_controller.dart';
import '../../../application/game_sounds.dart';
import '../../../application/settings.dart';
import '../../../domain/career.dart';
import '../../../domain/story_rules.dart';
import '../../../domain/venture.dart';
import '../life_event_dialog.dart';
import '../place_dialog.dart';
import '../lifestyle_creep.dart';
import '../work_feedback.dart';
import 'character.dart';
import 'confetti.dart';
import 'scene.dart';

/// The character with its career title. Tapping here, like anywhere empty,
/// is working; the character bounces on every tap and celebrates each
/// promotion to a new role with a jump, confetti, a banner and a fanfare.
class WorkArea extends ConsumerStatefulWidget {
  const WorkArea({super.key});

  /// How long a promotion celebration lasts.
  static const Duration celebration = Duration(milliseconds: 2200);

  /// When the "Lifestyle creep" notice follows a promotion.
  static const Duration lifestyleNoticeDelay = Duration(milliseconds: 1600);

  @override
  ConsumerState<WorkArea> createState() => _WorkAreaState();
}

class _WorkAreaState extends ConsumerState<WorkArea>
    with TickerProviderStateMixin {
  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
  );
  late final AnimationController _cheer = AnimationController(
    vsync: this,
    duration: WorkArea.celebration,
  );
  late final ValueNotifier<int> _taps = ref.read(workFeedbackProvider).taps;
  Timer? _creep;

  /// Changes for every promotion, so a fresh confetti burst plays.
  int _promotion = 0;
  String? _newRole;

  @override
  void initState() {
    super.initState();
    _taps.addListener(_onTap);
  }

  void _onTap() => _bounce.forward(from: 0);

  void _celebrate(String role) {
    setState(() {
      _promotion++;
      _newRole = role;
    });
    _cheer.forward(from: 0);
    ref.read(gameSoundsProvider).promotion();
    ref.read(gameHapticsProvider).heavy();
    // Once the cheering has had its moment, explain what changed.
    _creep?.cancel();
    _creep = Timer(WorkArea.lifestyleNoticeDelay, () {
      if (mounted) showLifestyleCreep(context, role);
    });
  }

  @override
  void dispose() {
    _taps.removeListener(_onTap);
    _creep?.cancel();
    _bounce.dispose();
    _cheer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final engine = ref.watch(gameEngineProvider);
    final career = ref.watch(
      gameControllerProvider.select((s) => engine.career(s)),
    );
    ref.listen(gameControllerProvider.select((s) => engine.roleIndex(s)), (
      before,
      after,
    ) {
      if (before == null || after <= before) return;
      // The role a scenario starts in is not a promotion.
      if (ref.read(gameControllerProvider.notifier).waitingToStart) return;
      _celebrate(careerLadder[after].name);
    });
    final colors = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        // The person shrinks on short screens so everything stays visible.
        final height = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : double.infinity;
        final showHint = height >= 150;
        final size = (height - (showHint ? 84 : 52)).clamp(36.0, 150.0);
        final person = _build(
          context,
          career,
          colors,
          size,
          showHint: showHint,
        );
        if (!constraints.hasBoundedHeight) return person;
        // The floor starts just above the character's feet, wherever the
        // free space puts them.
        final below = size * 0.12 + (showHint ? 72 : 46);
        final spare = max(0.0, height - size - (showHint ? 84 : 52));
        return Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: -16,
              right: -16,
              top: 6,
              bottom: -20,
              child: _Scene(floorInset: below + spare / 2 + 20),
            ),
            person,
            const Positioned(
              bottom: 2,
              left: 0,
              right: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [PlacePill(), LifeEventPill()],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _build(
    BuildContext context,
    CareerPosition career,
    ColorScheme colors,
    double size, {
    required bool showHint,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            height: size,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_bounce, _cheer]),
                    builder: (context, _) {
                      // A small hop on every tap: up a few pixels and a
                      // touch bigger, without squashing the body.
                      final t = sin(_bounce.value * pi);
                      // Two happy jumps when promoted.
                      final c = _cheer.value;
                      final cheering = _cheer.isAnimating && c < 0.9;
                      final jump = cheering ? -28 * sin(c * 2 * pi).abs() : 0.0;
                      return Transform.translate(
                        offset: Offset(0, jump - 5 * t),
                        child: Transform(
                          alignment: Alignment.bottomCenter,
                          transform: Matrix4.diagonal3Values(
                            1 + 0.025 * t,
                            1 + 0.025 * t,
                            1,
                          ),
                          child: Character(
                            role: career.role.name,
                            size: size,
                            cheering: cheering,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (_promotion > 0)
                  Positioned(
                    left: -150,
                    right: -150,
                    top: -60,
                    bottom: -60,
                    child: ConfettiBurst(key: ValueKey(_promotion), pieces: 60),
                  ),
                if (_newRole != null)
                  Positioned(
                    bottom: 6,
                    child: _PromotionBanner(role: _newRole!, animation: _cheer),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              career.title,
              key: const Key('career-title'),
              style: TextStyle(
                color: colors.onPrimaryContainer,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          if (showHint) const SizedBox(height: 6),
          if (showHint)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
              decoration: BoxDecoration(
                color: colors.surface.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Tap anywhere to work',
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The work place behind the character, as this life has made it.
class _Scene extends ConsumerWidget {
  const _Scene({required this.floorInset});

  final double floorInset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final (role, items, team, asleep, place) = ref.watch(
      gameControllerProvider.select(
        (s) => (
          engine.roleIndex(s),
          s.items,
          engine.ownedVentures(s, VentureGroup.team).length,
          engine.isNapping(s),
          s.story.place,
        ),
      ),
    );
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 600),
      layoutBuilder: (child, previous) =>
          Stack(fit: StackFit.expand, children: [...previous, ?child]),
      child: WorkScene(
        key: ValueKey((role, place)),
        roleIndex: role,
        items: items,
        team: team,
        floorInset: floorInset,
        place: place,
        asleep: asleep,
      ),
    );
  }
}

/// "Promoted to Junior!" that pops in and fades out with the celebration.
class _PromotionBanner extends StatelessWidget {
  const _PromotionBanner({required this.role, required this.animation});

  final String role;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = animation.value;
        if (!animation.isAnimating || t >= 1) return const SizedBox.shrink();
        final pop = Curves.elasticOut.transform((t * 4).clamp(0, 1));
        final fade = t > 0.8 ? (1 - t) / 0.2 : 1.0;
        return Opacity(
          opacity: fade.clamp(0, 1),
          child: Transform.scale(scale: 0.5 + 0.5 * pop, child: child),
        );
      },
      child: Container(
        key: const Key('promotion-banner'),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFF59E0B), Color(0xFFF43F5E)],
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: Color(0x40F43F5E),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Text(
          'Promoted to $role!',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}
