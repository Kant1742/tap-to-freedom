import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../application/game_controller.dart';
import 'panel/game_panel.dart';
import 'panel/panel_row.dart';
import 'widgets/character/character_look.dart';
import 'widgets/character/character_painter.dart';
import 'widgets/character/character_pose.dart';

/// What a window is about, which gives its color.
enum NewsTone {
  spending([Color(0xFFF472B6), Color(0xFFDB2777)]),
  danger([Color(0xFFF87171), Color(0xFFDC2626)]),
  money([Color(0xFF4ADE80), Color(0xFF16A34A)]),
  calm([Color(0xFF60A5FA), Color(0xFF2563EB)]),
  story([Color(0xFFA78BFA), Color(0xFF7C3AED)]),
  achievement([Color(0xFFFFD54A), Color(0xFFF5A301)]);

  const NewsTone(this.colors);

  final List<Color> colors;
}

/// The face the character makes while telling the news.
enum NewsMood {
  calm(CharacterPose(headTurn: 0.35, smile: 0.3)),
  happy(
    CharacterPose(
      headTurn: 0.35,
      headTilt: -0.05,
      smile: 1,
      mouthOpen: 0.8,
      browLift: 0.8,
    ),
  ),
  worried(
    CharacterPose(headTurn: 0.35, headTilt: 0.05, smile: -0.7, browLift: 0.9),
  ),

  /// A hand at the chin, looking up and away.
  thinking(
    CharacterPose(
      headTurn: 0.35,
      headTilt: 0.07,
      smile: -0.12,
      browLift: 0.5,
      gaze: Offset(0.8, -0.8),
      leftArm: ArmPose(0.35, 3.28, towards: 0.6),
    ),
  );

  const NewsMood(this.pose);

  final CharacterPose pose;
}

/// One short fact in a window: an icon, what it is, and its value.
typedef NewsFact = ({
  IconData icon,
  Color color,
  String label,
  String value,
  Color? valueColor,
});

/// The window for news: the player's character says in a speech bubble what
/// happened, and the facts stand under it in short rows.
class NewsWindow extends StatelessWidget {
  const NewsWindow({
    required this.tone,
    required this.speech,
    required this.title,
    required this.button,
    this.mood = NewsMood.calm,
    this.facts = const [],
    this.text,
    this.note,
    this.children = const [],
    this.showSpeaker = true,
    super.key,
  });

  final NewsTone tone;
  final NewsMood mood;

  /// What the character says, in a few words.
  final String speech;
  final String title;

  /// A sentence under the title, when the facts alone do not say it.
  final Widget? text;
  final List<NewsFact> facts;

  /// A short line under the facts, such as what helps now.
  final String? note;

  /// More under that, such as the answers to a question.
  final List<Widget> children;

  /// Whether the character shows; not when there is too little room.
  final bool showSpeaker;

  /// Closes the window; always in view.
  final Widget? button;

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.transparent,
    elevation: 0,
    insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
    child: NewsCard(this),
  );
}

/// The window itself, without the dialog around it.
class NewsCard extends StatelessWidget {
  const NewsCard(this.news, {super.key});

  final NewsWindow news;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: panelColor(context),
      elevation: 10,
      borderRadius: BorderRadius.circular(26),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (news.showSpeaker)
            _Speaker(tone: news.tone, mood: news.mood, speech: news.speech),
          // Scrolls on small phones; the button always shows.
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    news.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      height: 1.2,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (news.text != null) ...[
                    const SizedBox(height: 6),
                    DefaultTextStyle.merge(
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                      child: news.text!,
                    ),
                  ],
                  if (news.facts.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _Facts(news.facts),
                  ],
                  if (news.note != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      news.note!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                  ...news.children,
                ],
              ),
            ),
          ),
          if (news.button != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: FilledButtonTheme(
                data: FilledButtonThemeData(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: const StadiumBorder(),
                    textStyle: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                child: news.button!,
              ),
            ),
        ],
      ),
    );
  }
}

/// The colored top, with the character as it looks now and what it says.
class _Speaker extends ConsumerWidget {
  const _Speaker({
    required this.tone,
    required this.mood,
    required this.speech,
  });

  final NewsTone tone;
  final NewsMood mood;
  final String speech;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final (role, age) = ref.watch(
      gameControllerProvider.select(
        (s) => (engine.career(s).role.name, engine.ageYears(s)),
      ),
    );
    final bubble = panelCardColor(context);
    return LayoutBuilder(
      builder: (context, box) {
        // Smaller beside the words on a small phone.
        final size = box.maxWidth < 310 ? 196.0 : 236.0;
        return Container(
          constraints: const BoxConstraints(minHeight: 142),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: tone.colors,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                left: -0.19 * size,
                bottom: -0.43 * size,
                child: ExcludeSemantics(
                  child: CustomPaint(
                    size: Size.square(size),
                    painter: CharacterPainter(
                      look: CharacterLook.of(role, age: age),
                      pose: mood.pose,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(size * 0.64, 16, 14, 16),
                child: CustomPaint(
                  painter: _BubblePainter(bubble),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    child: Text(
                      speech,
                      key: const Key('news-speech'),
                      style: const TextStyle(
                        fontSize: 16,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A speech bubble with its tip on the left, towards the character.
class _BubblePainter extends CustomPainter {
  const _BubblePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final y = size.height / 2;
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18)),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(1, y - 9)
          ..lineTo(-12, y + 7)
          ..lineTo(1, y + 9)
          ..close(),
        paint,
      );
  }

  @override
  bool shouldRepaint(_BubblePainter old) => old.color != color;
}

class _Facts extends StatelessWidget {
  const _Facts(this.facts);

  final List<NewsFact> facts;

  @override
  Widget build(BuildContext context) {
    final line = Theme.of(context).colorScheme.outlineVariant;
    return Material(
      color: panelCardColor(context),
      borderRadius: BorderRadius.circular(16),
      child: Column(
        children: [
          for (final (i, fact) in facts.indexed) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: 54,
                color: line.withValues(alpha: 0.45),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: fact.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(fact.icon, size: 19, color: fact.color),
                  ),
                  const SizedBox(width: 10),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.textScalerOf(context).scale(118),
                    ),
                    child: Text(
                      fact.label,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      fact.value,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: fact.valueColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A short message that leaves by itself: a small card over the tab bar, in
/// the color of what it is about.
void showSmallNews(
  BuildContext context, {
  required Key key,
  required IconData icon,
  required NewsTone tone,
  required String title,
  String? text,
  int seconds = 3,
}) {
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        key: key,
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
        // Above the tab bar, so the tabs can still be tapped.
        margin: const EdgeInsets.fromLTRB(20, 0, 20, GamePanel.tabBarHeight),
        duration: Duration(seconds: seconds),
        content: _SmallNews(icon: icon, tone: tone, title: title, text: text),
      ),
    );
}

class _SmallNews extends StatelessWidget {
  const _SmallNews({
    required this.icon,
    required this.tone,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final NewsTone tone;
  final String title;
  final String? text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final light = Theme.of(context).brightness == Brightness.light;
    final color = tone.colors.last;
    return Material(
      // Tinted, so it does not melt into the white list behind it.
      color: Color.lerp(panelCardColor(context), color, light ? 0.16 : 0.25),
      elevation: 5,
      shadowColor: Colors.black45,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: BorderSide(color: color.withValues(alpha: 0.55), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 7, 14, 7),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: tone.colors,
                ),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 20, color: Colors.white),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.2,
                      fontWeight: FontWeight.w900,
                      color: light
                          ? Color.lerp(color, Colors.black, 0.2)
                          : tone.colors.first,
                    ),
                  ),
                  if (text != null)
                    Text(
                      text!,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.2,
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
