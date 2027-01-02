import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/close_window.dart';
import '../../app/theme.dart';
import '../../application/game_controller.dart';
import '../../application/share.dart';
import '../../domain/life_story.dart';
import '../../l10n/tr.dart';
import 'life_cards.dart';

/// Opens the pictures of the life that just ended.
Future<void> showShareLife(BuildContext context) =>
    showDialog<void>(context: context, builder: (_) => const ShareLifeWindow());

/// The pictures of a finished life, one swipe apart, and a button that
/// shares the one in view.
class ShareLifeWindow extends ConsumerStatefulWidget {
  const ShareLifeWindow({super.key});

  @override
  ConsumerState<ShareLifeWindow> createState() => _ShareLifeWindowState();
}

class _ShareLifeWindowState extends ConsumerState<ShareLifeWindow> {
  final PageController _pages = PageController();
  final GlobalKey _button = GlobalKey();
  late final LifeStory _story = LifeStory.of(
    ref.read(gameControllerProvider),
    ref.read(gameEngineProvider),
  );
  late final List<Widget> _cards = [
    HeadlineCard(_story),
    WholeLifeCard(_story),
    if (_story.ending == LifeEnding.fallen)
      LeftBehindCard(_story)
    else
      ReportCard(_story),
  ];
  late final List<GlobalKey> _drawings = [for (final _ in _cards) GlobalKey()];
  int _page = 0;
  bool _busy = false;
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(lifeCardIcon, context);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _share() async {
    final drawing = _drawings[_page].currentContext?.findRenderObject();
    final button = _button.currentContext?.findRenderObject();
    if (_busy || drawing is! RenderRepaintBoundary) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    var shared = false;
    try {
      final image = await drawing.toImage(pixelRatio: lifeCardSharpness);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      shared = await ref.read(sharePictureProvider)(
        png!.buffer.asUint8List(),
        text: tr('My life in Tap to Freedom'),
        from: button is RenderBox
            ? button.localToGlobal(Offset.zero) & button.size
            : null,
      );
    } on Object catch (e) {
      debugPrint('Could not draw the picture: $e');
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _failed = !shared;
    });
  }

  @override
  Widget build(BuildContext context) => Dialog(
    key: const Key('share-life-window'),
    backgroundColor: Colors.transparent,
    elevation: 0,
    insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: IconButton.filledTonal(
            key: const Key('share-close'),
            tooltip: tr('Close'),
            onPressed: () => closeWindow(context),
            icon: const Icon(Icons.close_rounded),
          ),
        ),
        const SizedBox(height: 8),
        Flexible(
          child: AspectRatio(
            aspectRatio: lifeCardSize.aspectRatio,
            child: PageView(
              key: const Key('life-cards'),
              controller: _pages,
              onPageChanged: (i) => setState(() {
                _page = i;
                _failed = false;
              }),
              children: [
                for (final (i, card) in _cards.indexed)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: FittedBox(
                      child: RepaintBoundary(key: _drawings[i], child: card),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _cards.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                margin: const EdgeInsets.all(3),
                width: i == _page ? 20 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i == _page ? Colors.white : Colors.white54,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (_failed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              tr('That did not work. Please try again.'),
              key: const Key('share-failed'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        FilledButton.icon(
          key: _button,
          style: FilledButton.styleFrom(
            minimumSize: const Size(220, 50),
            textStyle: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          onPressed: _busy ? null : _share,
          icon: const Icon(Icons.ios_share_rounded, size: 20),
          label: Text(tr('Share'), key: const Key('share-picture')),
        ),
      ],
    ),
  );
}
