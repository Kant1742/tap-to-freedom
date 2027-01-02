import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/close_window.dart';
import '../../../l10n/tr.dart';

/// Opens a details window, like the one for achievements. [builder] runs
/// again whenever the game changes, so prices and levels stay current.
/// A tap outside closes it.
Future<void> showDetails(
  BuildContext context,
  DetailsCard Function(BuildContext context, WidgetRef ref) builder,
) => showDialog<void>(
  context: context,
  barrierDismissible: true,
  barrierLabel: tr('Close'),
  builder: (_) => Consumer(builder: (context, ref, _) => builder(context, ref)),
);

/// The content of a details window: a round icon, a title, a description,
/// a few facts, and an optional action such as a Buy button.
class DetailsCard extends StatelessWidget {
  const DetailsCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
    this.facts = const [],
    this.action,
    this.note,
    this.flavor,
    super.key,
  });

  /// A funny line, shown in italics under the title.
  final String? flavor;

  final IconData icon;
  final Color color;
  final String title;
  final String description;

  /// Label and value pairs, one per line.
  final List<(String, String)> facts;
  final Widget? action;

  /// Small print under the facts, such as why something is locked.
  final String? note;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Dialog(
      key: const Key('details'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                key: const Key('details-close'),
                tooltip: tr('Close'),
                visualDensity: VisualDensity.compact,
                onPressed: () => closeWindow(context),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
            // Scrolls on small phones; the buttons always show.
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color.withValues(alpha: 0.15),
                      ),
                      child: Icon(icon, size: 34, color: color),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (flavor != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        flavor!,
                        key: const Key('details-flavor'),
                        textAlign: TextAlign.center,
                        style: text.bodyMedium?.copyWith(
                          fontStyle: FontStyle.italic,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      description,
                      textAlign: TextAlign.center,
                      style: text.bodyLarge,
                    ),
                    if (facts.isNotEmpty) const SizedBox(height: 12),
                    for (final (label, value) in facts)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: Text(label)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                value,
                                textAlign: TextAlign.end,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (note != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        note!,
                        textAlign: TextAlign.center,
                        style: text.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => closeWindow(context),
                  child: Text(tr('Close')),
                ),
                if (action != null) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: FittedBox(fit: BoxFit.scaleDown, child: action),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
