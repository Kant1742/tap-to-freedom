import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/close_window.dart';
import '../../app/theme.dart';
import '../../application/game_controller.dart';
import '../../application/game_sounds.dart';
import '../../domain/place.dart';
import '../../domain/place_rules.dart';
import '../../domain/scenario_rules.dart';
import 'panel/panel_row.dart';
import 'widgets/scene.dart';
import '../../l10n/tr.dart';

/// Says that it is time to choose where to live. Like a life event, it
/// never opens by itself, so a tap of work cannot choose by accident.
class PlacePill extends ConsumerWidget {
  const PlacePill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final due = ref.watch(
      gameControllerProvider.select((s) => engine.canChoosePlace(s)),
    );
    if (!due) return const SizedBox.shrink();
    return FilledButton.icon(
      key: const Key('place-pill'),
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFF0369A1),
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      onPressed: () => ref
          .read(gameControllerProvider.notifier)
          .whilePaused(
            () => showDialog<void>(
              context: context,
              builder: (_) => const PlaceDialog(),
            ),
          ),
      icon: const Icon(Icons.signpost_rounded, size: 18),
      label: Text(tr('Where will you live?')),
    );
  }
}

/// The places to choose from. Closing it keeps the question open.
class PlaceDialog extends ConsumerWidget {
  const PlaceDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final places = ref.watch(gameEngineProvider).config.places;
    return Dialog(
      key: const Key('place-dialog'),
      insetPadding: const EdgeInsets.all(20),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr('Where will you live?'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Text(
              tr('A big decision: it is for the rest of this life.'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 14),
            for (final place in places)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _PlaceCard(place),
              ),
          ],
        ),
      ),
    );
  }
}

class _PlaceCard extends ConsumerWidget {
  const _PlaceCard(this.place);

  final PlaceSpec place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final blockedBy = ref.watch(
      gameControllerProvider.select(
        (s) => engine.isPlaceBlocked(s, place.id)
            ? tr(engine.conditionsOf(s).label)
            : null,
      ),
    );
    final text = Theme.of(context).textTheme;
    return Opacity(
      opacity: blockedBy == null ? 1 : 0.6,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('place-${place.id}'),
          onTap: blockedBy != null
              ? null
              : () {
                  ref
                      .read(gameControllerProvider.notifier)
                      .choosePlace(place.id);
                  ref.read(gameSoundsProvider).purchase();
                  closeWindow(context);
                },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 84, child: PlaceView(place.id)),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            tr(place.name),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        if (blockedBy != null) LockBadge(blockedBy),
                      ],
                    ),
                    Text(tr(place.flavor), style: text.bodySmall),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 12,
                      children: [
                        for (final (line, good) in place.effects)
                          Text(
                            line,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: good ? AppTheme.gain : AppTheme.loss,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
