import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/close_window.dart';
import '../../../l10n/tr.dart';

/// Opens a tall sheet from the bottom with a fixed top bar: a handle to
/// swipe it down, a title and a close button. The content scrolls under
/// the bar; swiping down at the top of the content closes the sheet.
Future<void> showGameSheet(
  BuildContext context, {
  required IconData icon,
  required Color color,
  required String title,
  required List<Widget> Function(BuildContext context, WidgetRef ref) children,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.9,
    minChildSize: 0.5,
    maxChildSize: 1,
    snap: true,
    builder: (context, controller) => _GameSheet(
      icon: icon,
      color: color,
      title: title,
      controller: controller,
      children: children,
    ),
  ),
);

class _GameSheet extends StatelessWidget {
  const _GameSheet({
    required this.icon,
    required this.color,
    required this.title,
    required this.controller,
    required this.children,
  });

  final IconData icon;
  final Color color;
  final String title;
  final ScrollController controller;
  final List<Widget> Function(BuildContext context, WidgetRef ref) children;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        // A swipe down on the bar drags the whole sheet down.
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 8, 8),
          child: Column(
            children: [
              Container(
                key: const Key('sheet-handle'),
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: colors.onSurfaceVariant.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: color.withValues(alpha: 0.15),
                    child: Icon(icon, color: color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('sheet-close'),
                    tooltip: tr('Close'),
                    onPressed: () => closeWindow(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: Consumer(
            builder: (context, ref, _) => ListView(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              children: children(context, ref),
            ),
          ),
        ),
      ],
    );
  }
}
