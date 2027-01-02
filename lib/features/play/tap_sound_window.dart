import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/close_window.dart';
import '../../application/game_controller.dart';
import '../../application/game_sounds.dart';
import '../../application/settings.dart';
import '../../application/tap_sound.dart';
import '../../l10n/tr.dart';

/// Whether the player still has to choose a tap sound: on the first start,
/// and once after the update that brought the choice. It waits while sound
/// is off, because nothing could be heard.
final tapSoundMissingProvider = Provider<bool>(
  (ref) =>
      ref.watch(settingsProvider.select((s) => s.sound && s.tapSound == null)),
);

/// Asks for the tap sound over the game, with the game paused.
class TapSoundWindow extends ConsumerStatefulWidget {
  const TapSoundWindow({super.key});

  @override
  ConsumerState<TapSoundWindow> createState() => _TapSoundWindowState();
}

class _TapSoundWindowState extends ConsumerState<TapSoundWindow> {
  late final GameController _game;

  @override
  void initState() {
    super.initState();
    _game = ref.read(gameControllerProvider.notifier)..pause();
  }

  @override
  void dispose() {
    _game.resume();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const Stack(
    children: [
      Positioned.fill(child: ColoredBox(color: Color(0x99000000))),
      SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Card(child: _TapSoundChooser()),
          ),
        ),
      ),
    ],
  );
}

/// The same choice from Settings. Closing it without the button changes
/// nothing.
Future<void> showTapSoundDialog(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) => Dialog(
    insetPadding: const EdgeInsets.all(20),
    child: _TapSoundChooser(onChosen: () => closeWindow(context)),
  ),
);

/// The tap sounds in a list. Touching one selects it and plays it as a few
/// seconds of tapping; the button keeps it.
class _TapSoundChooser extends ConsumerStatefulWidget {
  const _TapSoundChooser({this.onChosen});

  final VoidCallback? onChosen;

  @override
  ConsumerState<_TapSoundChooser> createState() => _TapSoundChooserState();
}

class _TapSoundChooserState extends ConsumerState<_TapSoundChooser> {
  /// Enough taps to hear a melody.
  static const int _previewTaps = 16;
  static const Duration _previewGap = Duration(milliseconds: 170);

  late TapSound _selected =
      ref.read(settingsProvider).tapSound ?? TapSound.original;
  Timer? _preview;

  void _select(TapSound sound) {
    setState(() => _selected = sound);
    _preview?.cancel();
    final sounds = ref.read(gameSoundsProvider)..tap(sound);
    _preview = Timer.periodic(_previewGap, (timer) {
      sounds.tap(sound);
      if (timer.tick >= _previewTaps - 1) timer.cancel();
    });
  }

  void _keep() {
    _preview?.cancel();
    ref.read(settingsProvider.notifier).setTapSound(_selected);
    widget.onChosen?.call();
  }

  @override
  void dispose() {
    _preview?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ConstrainedBox(
      key: const Key('tap-sounds'),
      constraints: const BoxConstraints(maxWidth: 420),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              tr('Choose your tap sound'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              tr(
                'Touch one to hear it. You can change it any time in Settings.',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                height: 1.3,
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            // Scrolls on small phones; the button always shows.
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    for (final sound in TapSound.values)
                      _TapSoundRow(
                        sound: sound,
                        selected: sound == _selected,
                        onTap: () => _select(sound),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('keep-tap-sound'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: _keep,
                child: Text(
                  tr('Use this sound'),
                  style: const TextStyle(fontSize: 18),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TapSoundRow extends StatelessWidget {
  const _TapSoundRow({
    required this.sound,
    required this.selected,
    required this.onTap,
  });

  final TapSound sound;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final ink = selected ? colors.onPrimaryContainer : colors.onSurface;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        selected: selected,
        child: Material(
          color: selected
              ? colors.primaryContainer
              : colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: Key('tap-sound-${sound.name}'),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.play_circle_outline_rounded,
                    size: 28,
                    color: selected ? colors.primary : colors.outline,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr(sound.label),
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: ink,
                          ),
                        ),
                        Text(
                          tr(sound.description),
                          style: TextStyle(fontSize: 14, color: ink),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
