import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/game_controller.dart';
import '../../application/settings.dart';
import '../../l10n/tr.dart';

/// One first-time tip.
typedef Tip = ({IconData icon, Color color, String title, String text});

/// The tips for a first game, in order.
const List<Tip> firstTimeTips = [
  (
    icon: Icons.touch_app_rounded,
    color: Color(0xFF16A34A),
    title: 'Tap to work',
    text:
        'Tap anywhere on the top of the screen to work. Every tap earns '
        'your pay, shown on the Per tap tile.',
  ),
  (
    icon: Icons.bolt_rounded,
    color: Color(0xFFF59E0B),
    title: 'Mind your energy',
    text:
        'Each tap uses energy, and it refills slowly by itself. At zero, '
        'taps pay half. Coffee or sleeping in, both in the Life tab, '
        'give some back.',
  ),
  (
    icon: Icons.favorite_rounded,
    color: Color(0xFFEC4899),
    title: 'Choose how you live',
    text:
        'In the Life tab, under Lifestyle, you pick your home, food, '
        'health care and vacations. Cheap choices save money but cost '
        'happiness and health. '
        'If health runs out, this life is over.',
  ),
  (
    icon: Icons.trending_up_rounded,
    color: Color(0xFF0EA5E9),
    title: 'Invest in your career',
    text:
        'Buy upgrades in the Work tab early: they raise your pay and lead '
        'to promotions. Without them, your pay will not keep up with your '
        'bills.',
  ),
];

/// Whether the tips are on screen.
class TipsNotifier extends Notifier<bool> {
  Completer<void>? _closed;

  @override
  bool build() => false;

  /// Shows the tips. The returned future ends when the player closes them.
  Future<void> show() {
    state = true;
    return (_closed ??= Completer<void>()).future;
  }

  /// Closes the tips, remembers they were seen, and starts the clock of a
  /// new game that was waiting for them.
  void finish() {
    state = false;
    ref.read(settingsProvider.notifier).markTipsSeen();
    ref.read(gameControllerProvider.notifier).startPlaying();
    _closed?.complete();
    _closed = null;
  }
}

final tipsProvider = NotifierProvider<TipsNotifier, bool>(TipsNotifier.new);

/// A card with one tip at a time, dots for where you are, Skip and Next.
class TipsOverlay extends ConsumerStatefulWidget {
  const TipsOverlay({super.key});

  @override
  ConsumerState<TipsOverlay> createState() => _TipsOverlayState();
}

class _TipsOverlayState extends ConsumerState<TipsOverlay> {
  int _index = 0;

  void _next() {
    if (_index < firstTimeTips.length - 1) {
      setState(() => _index++);
    } else {
      ref.read(tipsProvider.notifier).finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tip = firstTimeTips[_index];
    final colors = Theme.of(context).colorScheme;
    final last = _index == firstTimeTips.length - 1;

    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: Color(0x99000000))),
        Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              key: const Key('tips'),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Column(
                    key: ValueKey(_index),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        tr('Tip {count} of {all}', {
                          'count': _index + 1,
                          'all': firstTimeTips.length,
                        }),
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: colors.outline),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: tip.color,
                        ),
                        child: Icon(tip.icon, size: 40, color: Colors.white),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        tr(tip.title),
                        key: const Key('tip-title'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        tr(tip.text),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          height: 1.35,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < firstTimeTips.length; i++)
                            Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i == _index
                                    ? colors.primary
                                    : colors.outlineVariant,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          if (!last)
                            TextButton(
                              key: const Key('tips-skip'),
                              onPressed: ref.read(tipsProvider.notifier).finish,
                              child: Text(
                                tr('{gig|Skip|Skip}', {'gig': false}),
                              ),
                            ),
                          const Spacer(),
                          FilledButton(
                            key: const Key('tips-next'),
                            onPressed: _next,
                            child: Text(last ? tr('Got it') : tr('Next')),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
