import 'dart:async';
import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/game_controller.dart';
import '../../../application/game_sounds.dart';
import '../../../application/settings.dart';
import '../../../domain/career.dart';
import '../../../domain/game_engine.dart';
import '../../../domain/game_state.dart';
import '../../../domain/life.dart';
import '../../../domain/story_rules.dart';
import '../../../domain/venture.dart';
import '../life_event_dialog.dart';
import '../name_child.dart';
import '../place_dialog.dart';
import '../lifestyle_creep.dart';
import '../panel/one_time_tab.dart';
import '../work_feedback.dart';
import 'character.dart';
import 'character/character_look.dart';
import 'character/character_motion.dart';
import 'confetti.dart';
import 'scene.dart';
import 'tap_field.dart';
import '../../../l10n/tr.dart';

/// Whether the character breathes, blinks and looks around by itself. Off in
/// tests, which wait for the screen to come to rest.
final idleMotionProvider = Provider<bool>((ref) => true);

/// The character with its career title. Tapping here, like anywhere empty,
/// is working; the character bounces on every tap and celebrates
/// each promotion to a new role with jumps in its new clothes, confetti, a
/// banner and a fanfare.
class WorkArea extends ConsumerStatefulWidget {
  const WorkArea({super.key});

  /// How long a promotion celebration lasts.
  static const Duration celebration = Duration(milliseconds: 2200);

  /// When the "Lifestyle creep" notice follows a promotion.
  static const Duration lifestyleNoticeDelay = Duration(milliseconds: 2000);

  @override
  ConsumerState<WorkArea> createState() => _WorkAreaState();
}

class _WorkAreaState extends ConsumerState<WorkArea>
    with TickerProviderStateMixin {
  late final CharacterMotion _motion = CharacterMotion(
    look: _look(ref.read(gameControllerProvider)),
  );
  late final Ticker _ticker = createTicker(_tick);
  Duration _ticked = Duration.zero;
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
    _motion.feel(_mood(ref.read(gameControllerProvider)));
  }

  GameEngine get _engine => ref.read(gameEngineProvider);

  CharacterLook _look(GameState state) => CharacterLook.of(
    _engine.career(state).role.name,
    age: _engine.ageYears(state),
  );

  CharacterMood _mood(GameState state) {
    if (_engine.isNapping(state)) return CharacterMood.asleep;
    // Energy comes back a little between taps, so it stays tired until there
    // is enough to work with again.
    final wasTired = _motion.mood == CharacterMood.tired;
    if (_engine.isTired(state) ||
        wasTired && state.life.energy < 12 * lifePoint) {
      return CharacterMood.tired;
    }
    return state.life.happiness < _engine.config.lowHappiness * lifePoint
        ? CharacterMood.unhappy
        : CharacterMood.fine;
  }

  /// Everything bought for good; it only grows within one life.
  static int _owned(GameState state) =>
      state.upgradeLevels.values.fold<int>(0, (sum, level) => sum + level) +
      state.skills.values.fold<int>(0, (sum, level) => sum + level) +
      state.items.length +
      state.life.upgrades.length +
      state.story.ventures.length;

  void _tick(Duration elapsed) {
    final seconds = (elapsed - _ticked).inMicroseconds / 1e6;
    // Just breathing needs no more than 30 pictures a second.
    if (_motion.isCalm && seconds < 1 / 32) return;
    _ticked = elapsed;
    _motion.advance(seconds);
    if (_motion.isAtRest) _ticker.stop();
  }

  void _wake() {
    if (_ticker.isActive) return;
    _ticked = Duration.zero;
    _ticker.start();
  }

  void _onTap() {
    _bounce.forward(from: 0);
    _motion.tap();
    _wake();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motion.idleMotion =
        ref.read(idleMotionProvider) &&
        !MediaQuery.disableAnimationsOf(context);
    _wake();
  }

  void _celebrate(String role) {
    _motion.cheer(_look(ref.read(gameControllerProvider)));
    _wake();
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
      if (mounted && !ref.read(gameControllerProvider).isOver) {
        showLifestyleCreep(context, role);
      }
    });
  }

  @override
  void dispose() {
    _taps.removeListener(_onTap);
    _creep?.cancel();
    _ticker.dispose();
    _motion.dispose();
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
    final teamStopped = ref.watch(
      gameControllerProvider.select(
        (s) =>
            engine.isTeamIdle(s) &&
            engine.ownedVentures(s, VentureGroup.team).isNotEmpty,
      ),
    );
    ref.listen(
      gameControllerProvider.select(
        (s) => (engine.roleIndex(s), engine.ageYears(s)),
      ),
      (before, after) {
        // A birthday is not a promotion, and neither is the role a scenario
        // starts in.
        if (before == null ||
            after.$1 <= before.$1 ||
            ref.read(gameControllerProvider.notifier).waitingToStart) {
          _motion.dress(_look(ref.read(gameControllerProvider)));
          return;
        }
        _celebrate(tr(careerLadder[after.$1].name));
      },
    );
    ref.listen(gameControllerProvider.select(_owned), (before, after) {
      if (before == null || after <= before) return;
      if (ref.read(gameControllerProvider.notifier).waitingToStart) return;
      _motion.proud();
      _wake();
    });
    ref.listen(gameControllerProvider.select(_mood), (_, mood) {
      _motion.feel(mood);
      _wake();
    });
    final colors = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        // The person shrinks on short screens so everything stays visible.
        final height = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : double.infinity;
        // From Middle up, everyone knows how to work.
        final hint = height < 150
            ? null
            : teamStopped
            ? tr('Your team stopped. Tap to work')
            : roleIndexOf(career.role.name) < roleIndexOf('Middle')
            ? tr('Tap anywhere to work')
            : null;
        final showHint = hint != null;
        final size = (height - (showHint ? 84 : 52)).clamp(36.0, 184.0);
        final person = _build(context, career, colors, size, hint: hint);
        if (!constraints.hasBoundedHeight) return person;
        // The floor starts just above the character's feet, wherever the
        // free space puts them.
        final below = size * 0.09 + (showHint ? 72 : 46);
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
              child: _Scene(floorInset: below + spare * 0.7 + 20),
            ),
            const Positioned(left: -6, top: 16, child: _ToolBadges()),
            // A little above the middle, clear of the pills at the bottom.
            Padding(
              padding: EdgeInsets.only(bottom: spare * 0.4),
              child: person,
            ),
            const Positioned(
              bottom: 2,
              left: 0,
              right: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  NotWork(child: PlacePill()),
                  NotWork(child: NameChildPill()),
                  NotWork(child: LifeEventPill()),
                ],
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
    required String? hint,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      // Large text needs a little more room than a small phone has.
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
                          return Transform.translate(
                            offset: Offset(0, -5 * t),
                            child: Transform(
                              key: const Key('tap-bounce'),
                              alignment: Alignment.bottomCenter,
                              transform: Matrix4.diagonal3Values(
                                1 + 0.025 * t,
                                1 + 0.025 * t,
                                1,
                              ),
                              child: Character(
                                role: career.role.name,
                                size: size,
                                cheering:
                                    _cheer.isAnimating && _cheer.value < 0.9,
                                motion: _motion,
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
                        child: ConfettiBurst(
                          key: ValueKey(_promotion),
                          pieces: 60,
                        ),
                      ),
                    if (_newRole != null)
                      Positioned(
                        bottom: 6,
                        child: _PromotionBanner(
                          role: _newRole!,
                          animation: _cheer,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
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
              if (hint != null) const SizedBox(height: 6),
              if (hint != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surface.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    hint,
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),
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

/// The tools that are no furniture, as small badges in the corner of the
/// office. Tapping them is working, like everywhere else.
class _ToolBadges extends ConsumerWidget {
  const _ToolBadges();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(gameControllerProvider.select((s) => s.items));
    final colors = Theme.of(context).colorScheme;
    return IgnorePointer(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final id in const ['headphones', 'internet'])
            if (items.contains(id))
              Container(
                key: Key('tool-badge-$id'),
                width: 28,
                height: 28,
                margin: const EdgeInsets.only(right: 6),
                decoration: BoxDecoration(
                  color: colors.surface.withValues(alpha: 0.92),
                  shape: BoxShape.circle,
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x26000000),
                      blurRadius: 3,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: Icon(
                  TeamToolsTab.looks[id]!.$1,
                  size: 17,
                  color: TeamToolsTab.looks[id]!.$2,
                ),
              ),
        ],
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
          tr('Promoted to {role}!', {'role': role}),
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
