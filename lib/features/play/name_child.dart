import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/close_window.dart';
import '../../application/game_controller.dart';
import '../../domain/child.dart';
import 'news_window.dart';
import '../../l10n/tr.dart';

/// Waits until the player names a newborn, when that has not happened yet.
class NameChildPill extends ConsumerWidget {
  const NameChildPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final child = ref.watch(
      gameControllerProvider.select(
        (s) => s.isOver
            ? null
            : s.story.children.where((c) => !c.named).firstOrNull,
      ),
    );
    if (child == null) return const SizedBox.shrink();
    return FilledButton.icon(
      key: const Key('name-child-pill'),
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFFDB2777),
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      onPressed: () => showNameChild(context, ref),
      icon: const Icon(Icons.child_friendly_rounded, size: 18),
      label: Text(child.tell('Name your {son}')),
    );
  }
}

/// Opens the window to name the next child without a name.
Future<void> showNameChild(BuildContext context, WidgetRef ref) async {
  final s = ref.read(gameControllerProvider);
  final index = s.isOver ? -1 : s.story.children.indexWhere((c) => !c.named);
  if (index < 0) return;
  await ref
      .read(gameControllerProvider.notifier)
      .whilePaused(
        () => showDialog<void>(
          context: context,
          builder: (_) => NameChildWindow(index: index),
        ),
      );
}

/// Asks for the child's name. Closing it keeps the question open.
class NameChildWindow extends ConsumerStatefulWidget {
  const NameChildWindow({required this.index, super.key});

  /// The child's number in the family.
  final int index;

  @override
  ConsumerState<NameChildWindow> createState() => _NameChildWindowState();
}

class _NameChildWindowState extends ConsumerState<NameChildWindow> {
  late final List<Child> _children = ref
      .read(gameControllerProvider)
      .story
      .children;
  late final Child _child = _children[widget.index];
  late final TextEditingController _name = TextEditingController(
    text: _child.name,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _suggest() {
    final names = Child.suggestions([
      for (final c in _children)
        if (c != _child) c,
    ], girl: _child.isGirl);
    _name.text = names[(names.indexOf(_name.text) + 1) % names.length];
  }

  void _done() {
    if (Child.cleanName(_name.text) == null) return;
    ref
        .read(gameControllerProvider.notifier)
        .nameChild(widget.index, _name.text);
    closeWindow(context);
  }

  @override
  Widget build(BuildContext context) {
    final child = _child;
    return NewsWindow(
      key: const Key('name-child-window'),
      tone: NewsTone.spending,
      mood: NewsMood.happy,
      speech: tr('Hello, little one!'),
      // The keyboard needs the room.
      showSpeaker: MediaQuery.viewInsetsOf(context).bottom == 0,
      title: child.isGirl ? tr("It's a girl!") : tr("It's a boy!"),
      text: Text(child.tell('What is the name of your {son}?')),
      button: ValueListenableBuilder(
        valueListenable: _name,
        builder: (context, typed, _) => FilledButton(
          key: const Key('name-child-done'),
          onPressed: Child.cleanName(typed.text) == null ? null : _done,
          child: Text(child.tell('This is {his} name')),
        ),
      ),
      children: [
        const SizedBox(height: 12),
        TextField(
          key: const Key('child-name'),
          controller: _name,
          maxLength: Child.maxNameLength,
          textAlign: TextAlign.center,
          textCapitalization: TextCapitalization.words,
          autocorrect: false,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
          decoration: InputDecoration(
            counterText: '',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              key: const Key('another-name'),
              tooltip: tr('Another name'),
              onPressed: _suggest,
              icon: const Icon(Icons.casino_rounded),
            ),
          ),
          onSubmitted: (_) => _done(),
        ),
      ],
    );
  }
}
