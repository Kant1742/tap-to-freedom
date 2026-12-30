import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/close_window.dart';
import '../../application/game_controller.dart';

/// Real time without a touch after which the game pauses.
final idleLimitProvider = Provider<Duration>(
  (ref) => const Duration(minutes: 5),
);

/// Pauses the game when nobody has touched the screen for a while, and asks
/// whether the player is ready to go on. Invisible itself.
class IdlePause extends ConsumerStatefulWidget {
  const IdlePause({super.key});

  @override
  ConsumerState<IdlePause> createState() => _IdlePauseState();
}

class _IdlePauseState extends ConsumerState<IdlePause> {
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Hears every touch in the app, on dialogs and sheets too.
    GestureBinding.instance.pointerRouter.addGlobalRoute(_touched);
    _lifecycle = AppLifecycleListener(onResume: _restart);
    _restart();
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_touched);
    _lifecycle.dispose();
    _timer?.cancel();
    super.dispose();
  }

  void _touched(PointerEvent event) {
    // A mouse that only moves over a browser window is not playing.
    if (event is PointerDownEvent ||
        event is PointerMoveEvent ||
        event is PointerSignalEvent) {
      _restart();
    }
  }

  void _restart() {
    _timer?.cancel();
    _timer = Timer(ref.read(idleLimitProvider), _idle);
  }

  Future<void> _idle() async {
    final game = ref.read(gameControllerProvider.notifier);
    // Something else already holds the clock, such as a question or the
    // settings: nothing can happen to the player meanwhile.
    if (game.isRunning) {
      await game.whilePaused(
        () => showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => const _ReadyDialog(),
        ),
      );
    }
    if (mounted) _restart();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _ReadyDialog extends StatelessWidget {
  const _ReadyDialog();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      key: const Key('idle-pause'),
      icon: CircleAvatar(
        radius: 32,
        backgroundColor: colors.primary,
        child: Icon(Icons.pause_rounded, size: 38, color: colors.onPrimary),
      ),
      title: const Text(
        'Game paused',
        style: TextStyle(fontWeight: FontWeight.w900),
      ),
      content: Text(
        'You were away for a while, so time stopped. Ready to continue?',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyLarge,
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        FilledButton(
          key: const Key('idle-continue'),
          onPressed: () => closeWindow(context),
          child: const Text('Continue'),
        ),
      ],
    );
  }
}
