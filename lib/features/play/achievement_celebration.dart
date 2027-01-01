import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../application/game_controller.dart';
import '../../application/game_sounds.dart';
import '../../application/settings.dart';
import '../../domain/achievement.dart';
import 'widgets/confetti.dart';
import 'widgets/work_area.dart';

/// Whether an achievement's window is open, or about to be.
class CelebratingNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) {
    if (state != value) state = value;
  }
}

final celebratingProvider = NotifierProvider<CelebratingNotifier, bool>(
  CelebratingNotifier.new,
);

/// Shows a window with confetti and a sparkle sound for every achievement
/// reached, one after another. Each stays until the player closes it;
/// tapping around it keeps working.
class AchievementCelebration extends ConsumerStatefulWidget {
  const AchievementCelebration({super.key});

  @override
  ConsumerState<AchievementCelebration> createState() =>
      _AchievementCelebrationState();
}

class _AchievementCelebrationState extends ConsumerState<AchievementCelebration>
    with SingleTickerProviderStateMixin {
  final List<AchievementSpec> _queue = [];
  AchievementSpec? _current;
  Timer? _promotionTimer;

  /// Whether the promotion still has the screen: first its celebration, then
  /// the window about what changed.
  bool _afterPromotion = false;
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );

  void _tell() => ref
      .read(celebratingProvider.notifier)
      .set(_current != null || _afterPromotion);

  void _reached(
    Set<String> before,
    Set<String> after, {
    required bool promoted,
  }) {
    // What a scenario starts with is not news.
    if (ref.read(gameControllerProvider.notifier).waitingToStart) return;
    final engine = ref.read(gameEngineProvider);
    for (final id in after.difference(before)) {
      final spec = engine.achievementById(id);
      if (spec != null) _queue.add(spec);
    }
    if (_current != null || _afterPromotion) return;
    if (promoted && _queue.isNotEmpty) {
      // The promotion's own celebration comes first, in full view, and then
      // its window. Two windows at once would cover each other.
      _afterPromotion = true;
      _promotionTimer = Timer(
        WorkArea.lifestyleNoticeDelay + const Duration(milliseconds: 100),
        _promotionSeen,
      );
      _tell();
    } else {
      _showNext();
    }
  }

  void _clear() {
    _queue.clear();
    _promotionTimer?.cancel();
    _afterPromotion = false;
    if (_current != null) setState(() => _current = null);
    _tell();
  }

  void _promotionSeen() {
    if (!_afterPromotion || (_promotionTimer?.isActive ?? false)) return;
    if (!(ModalRoute.isCurrentOf(context) ?? true)) return;
    _afterPromotion = false;
    _showNext();
  }

  /// Also called when a window on top of the game closes.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    ModalRoute.isCurrentOf(context);
    _promotionSeen();
  }

  void _showNext() {
    if (_queue.isEmpty) {
      setState(() => _current = null);
      _tell();
      return;
    }
    setState(() => _current = _queue.removeAt(0));
    _tell();
    _intro.forward(from: 0);
    ref.read(gameSoundsProvider).achievement();
    ref.read(gameHapticsProvider).medium();
  }

  @override
  void dispose() {
    _promotionTimer?.cancel();
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final engine = ref.watch(gameEngineProvider);
    ref.listen(
      gameControllerProvider.select(
        (s) => (s.achievements, engine.roleIndex(s)),
      ),
      (before, after) {
        if (before == null) return;
        // Achievements are never lost, so this is a new life. What the last one
        // still had to show is over.
        if (!after.$1.containsAll(before.$1)) return _clear();
        _reached(before.$1, after.$1, promoted: after.$2 > before.$2);
      },
    );
    final current = _current;
    if (current == null) return const SizedBox.shrink();

    final pop = CurvedAnimation(parent: _intro, curve: Curves.elasticOut);
    final fade = CurvedAnimation(parent: _intro, curve: Curves.easeOut);
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          // Taps around the window still reach the game, so a celebration
          // never interrupts work.
          Positioned.fill(
            child: IgnorePointer(
              child: FadeTransition(
                opacity: fade,
                child: const ColoredBox(color: Color(0x40000000)),
              ),
            ),
          ),
          Center(
            child: ScaleTransition(
              scale: pop,
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Card(
                  key: const Key('achievement-window'),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 76,
                          height: 76,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [Color(0xFFFDE68A), Color(0xFFF59E0B)],
                            ),
                          ),
                          child: const Icon(
                            Icons.emoji_events_rounded,
                            size: 42,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Achievement reached!',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          current.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          current.description,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Reward: ${current.bonus.describe()}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppTheme.gain,
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: _showNext,
                          child: const Text('Awesome!'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: ConfettiBurst(
                key: ValueKey(current.id),
                pieces: 40,
                power: 0.7,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
