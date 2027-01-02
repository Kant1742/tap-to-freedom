import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/life_story.dart';
import '../../l10n/tr.dart';
import '../play/widgets/character/character_look.dart';
import '../play/widgets/character/character_painter.dart';
import '../play/widgets/character/character_pose.dart';
import '../play/widgets/scene.dart';

/// The pictures of a finished life that the player can share. They are drawn
/// at one fixed size, so they come out the same on every phone.
const Size lifeCardSize = Size(360, 450);

/// Makes a picture of 1080 x 1350 pixels.
const double lifeCardSharpness = 3;

const ImageProvider lifeCardIcon = AssetImage('assets/images/icon.png');

const Color _green = Color(0xFF16A34A);
const Color _red = Color(0xFFDC2626);
const Color _blue = Color(0xFF2563EB);
const Color _amber = Color(0xFFD97706);
const Color _ink = Color(0xFF17211B);
const Color _darkGreen = Color(0xFF14532D);
const Color _night = Color(0xFF0F1B3D);
const Color _navy = Color(0xFF1E3A5F);
const Color _slate = Color(0xFF64748B);

const CharacterPose _glad = CharacterPose(
  headTurn: 0.35,
  headTilt: -0.05,
  smile: 1,
  mouthOpen: 0.8,
  browLift: 0.8,
);
const CharacterPose _calm = CharacterPose(headTurn: 0.35, smile: 0.4);
const CharacterPose _serious = CharacterPose(
  headTurn: 0.35,
  headTilt: 0.03,
  smile: 0.15,
  browLift: 0.4,
);
const CharacterPose _sad = CharacterPose(
  headTurn: 0.35,
  headTilt: 0.05,
  smile: -0.6,
  browLift: 0.9,
);

/// Whether he has a family that likes him.
bool _isWarm(LifeStory story) =>
    story.grades.isNotEmpty && 'AB'.contains(story.grades.last.grade[0]);

CharacterPose _faceOf(LifeStory story) => switch (story.ending) {
  LifeEnding.retired => _isWarm(story) ? _calm : _serious,
  _ => _sad,
};

TextStyle _style(
  double size,
  FontWeight weight,
  Color color, [
  double? height,
]) => TextStyle(
  fontFamily: AppTheme.fontFamily,
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: height ?? 1.15,
);

/// The fixed size, the light colors and the normal text size every picture
/// has, whatever the phone is set to.
class _Card extends StatelessWidget {
  const _Card({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery.withNoTextScaling(
    child: Theme(
      data: AppTheme.light,
      child: SizedBox.fromSize(
        size: lifeCardSize,
        child: Material(color: color, child: child),
      ),
    ),
  );
}

/// Text that gets smaller instead of running out of its line.
class _Fit extends StatelessWidget {
  const _Fit(this.text, this.style);

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text(text, maxLines: 1, style: style),
  );
}

class _Brand extends StatelessWidget {
  const _Brand(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: const Image(image: lifeCardIcon, width: 24, height: 24),
      ),
      const SizedBox(width: 7),
      Text('Tap to Freedom', style: _style(14, FontWeight.w900, color)),
    ],
  );
}

/// The head and shoulders of the character.
class _Face extends StatelessWidget {
  const _Face({
    required this.role,
    required this.age,
    required this.size,
    required this.color,
    required this.pose,
    this.radius,
  });

  final String role;
  final int age;
  final double size;
  final Color color;
  final CharacterPose pose;
  final double? radius;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius ?? size / 2),
    child: Container(
      width: size,
      height: size,
      color: color,
      child: OverflowBox(
        maxWidth: size * 2,
        maxHeight: size * 2,
        alignment: Alignment.topCenter,
        child: Padding(
          padding: EdgeInsets.only(top: size * 0.1),
          child: CustomPaint(
            size: Size.square(size * 1.75),
            painter: CharacterPainter(
              look: CharacterLook.of(role, age: age),
              pose: pose,
            ),
          ),
        ),
      ),
    ),
  );
}

/// One big line, the character, what he left behind, and his best and worst
/// decision.
class HeadlineCard extends StatelessWidget {
  const HeadlineCard(this.story, {super.key});

  final LifeStory story;

  @override
  Widget build(BuildContext context) {
    final decisions = [
      if (story.best case final best?)
        _Decision(
          icon: Icons.thumb_up_rounded,
          color: _green,
          label: tr('Best decision'),
          text: best,
        ),
      if (story.worst case final worst?)
        _Decision(
          icon: Icons.thumb_down_rounded,
          color: _red,
          label: tr('Worst decision'),
          text: worst,
        ),
    ];
    return _Card(
      color: _night,
      child: Stack(
        children: [
          Positioned.fill(
            bottom: 120,
            child: WorkScene(
              roleIndex: story.roleIndex,
              items: const {},
              team: 0,
              floorInset: 34,
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, 0.3, 0.5, 0.75, 1],
                  colors: [
                    _night,
                    Color(0xD90F1B3D),
                    Color(0x000F1B3D),
                    Color(0x660F1B3D),
                    _night,
                  ],
                ),
              ),
            ),
          ),
          // Down to the middle of the first decision, which covers the cut.
          Positioned(
            left: -28,
            top: 0,
            width: 268,
            height: 325 + 57.0 * (2 - decisions.length),
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.topCenter,
                minHeight: 418,
                maxHeight: 418,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: CustomPaint(
                    size: const Size.square(268),
                    painter: CharacterPainter(
                      look: CharacterLook.of(story.role, age: story.age),
                      pose: _faceOf(story),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 16,
            top: 14,
            height: 122,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 324,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      story.title,
                      style: _style(
                        38,
                        FontWeight.w900,
                        const Color(0xFFFFD54A),
                        1.05,
                      ),
                    ),
                    Text(
                      story.punchline,
                      key: const Key('life-punchline'),
                      style: _style(38, FontWeight.w900, Colors.white, 1.05),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            right: 14,
            top: 158,
            width: 170,
            child: Column(
              children: [
                _Pill(
                  label: tr('Net worth at {age}', {'age': story.age}),
                  text: story.worth.formatCompact(),
                  size: 28,
                  colors: story.worth.isNegative
                      ? const [Color(0xFFF87171), _red]
                      : const [Color(0xFF34D399), Color(0xFF059669)],
                ),
                const SizedBox(height: 7),
                _Pill(
                  label: tr('Family'),
                  text: story.family,
                  size: 17,
                  colors: const [Color(0xFFF472B6), Color(0xFFDB2777)],
                ),
              ],
            ),
          ),
          Positioned(
            left: 14,
            right: 14,
            bottom: 44,
            height: 108,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                for (final (i, d) in decisions.indexed) ...[
                  if (i > 0) const SizedBox(height: 7),
                  d,
                ],
              ],
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 11,
            child: _Brand(Colors.white),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.text,
    required this.size,
    required this.colors,
  });

  final String label;
  final String text;
  final double size;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(14, 9, 10, 10),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      gradient: LinearGradient(colors: colors),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _style(12, FontWeight.w800, Colors.white)),
        _Fit(text, _style(size, FontWeight.w900, Colors.white)),
      ],
    ),
  );
}

class _Decision extends StatelessWidget {
  const _Decision({
    required this.icon,
    required this.color,
    required this.label,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    height: 50,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 19, color: color),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: _style(11.5, FontWeight.w800, color)),
              _Fit(text, _style(13.5, FontWeight.w800, _ink)),
            ],
          ),
        ),
      ],
    ),
  );
}

/// The life from the start to the end, with the face and the money of each
/// moment.
class WholeLifeCard extends StatelessWidget {
  const WholeLifeCard(this.story, {super.key});

  final LifeStory story;

  static const List<Color> _colors = [
    Color(0xFF60A5FA),
    Color(0xFFF472B6),
    Color(0xFF4ADE80),
    Color(0xFFA78BFA),
    Color(0xFF2DD4BF),
    Color(0xFFFFC42E),
  ];

  @override
  Widget build(BuildContext context) {
    final moments = story.moments;
    return _Card(
      color: const Color(0xFFF1F8F3),
      child: Column(
        children: [
          Container(
            height: 58,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF34D399), Color(0xFF059669)],
              ),
            ),
            child: FittedBox(
              child: Text(
                story.rich
                    ? tr('Broke at {from}. Rich at {to}.', {
                        'from': story.startAge,
                        'to': story.age,
                      })
                    : tr('My life, {from} to {to}', {
                        'from': story.startAge,
                        'to': story.age,
                      }),
                style: _style(25, FontWeight.w900, Colors.white),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 5, 16, 3),
              child: Stack(
                children: [
                  // The line of life, behind the faces.
                  const Positioned(
                    left: 25.5,
                    top: 30,
                    bottom: 30,
                    child: SizedBox(
                      width: 4,
                      child: ColoredBox(color: Color(0xFFC7DECF)),
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      for (final (i, m) in moments.indexed)
                        _row(
                          m,
                          m.mood < 0
                              ? const Color(0xFFF87171)
                              : _colors[i % _colors.length],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(bottom: 11),
            child: _Brand(_darkGreen),
          ),
        ],
      ),
    );
  }

  Widget _row(LifeMoment m, Color color) => Row(
    children: [
      Container(
        padding: const EdgeInsets.all(2.5),
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: _Face(
          role: m.role,
          age: m.age,
          size: 50,
          color: color,
          pose: m.mood < 0
              ? _sad
              : m.mood >= 45
              ? _glad
              : _calm,
        ),
      ),
      const SizedBox(width: 10),
      SizedBox(
        width: 36,
        child: _Fit('${m.age}', _style(27, FontWeight.w900, _darkGreen)),
      ),
      const SizedBox(width: 4),
      Expanded(
        child: Text(
          m.text,
          maxLines: 3,
          style: _style(13.5, FontWeight.w800, _ink),
        ),
      ),
      const SizedBox(width: 6),
      if (m.worth case final worth?)
        Text(
          worth.formatCompact(),
          style: _style(
            15,
            FontWeight.w900,
            worth.isNegative ? _red : AppTheme.gain,
          ),
        ),
    ],
  );
}

/// Grades for everything that matters, and a comment.
class ReportCard extends StatelessWidget {
  const ReportCard(this.story, {super.key});

  final LifeStory story;

  static Color _gradeColor(String grade) => switch (grade[0]) {
    'A' => _green,
    'B' => _blue,
    'C' => _amber,
    _ => _red,
  };

  @override
  Widget build(BuildContext context) {
    final warm = _isWarm(story);
    return _Card(
      color: const Color(0xFF7C3AED),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
        child: Column(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEF),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _top(),
                    const SizedBox(height: 8),
                    for (final g in story.grades) Expanded(child: _grade(g)),
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 7, 12, 8),
                      decoration: BoxDecoration(
                        color: warm
                            ? const Color(0xFFDCFCE7)
                            : const Color(0xFFFDE9E7),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr('Comment'),
                            style: _style(
                              11.5,
                              FontWeight.w800,
                              warm ? _green : _red,
                            ),
                          ),
                          Text(
                            story.comment,
                            maxLines: 2,
                            style: _style(15, FontWeight.w800, _ink),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 44, child: _Brand(Colors.white)),
          ],
        ),
      ),
    );
  }

  Widget _top() {
    final years = tr('Age {from} to {to}', {
      'from': story.startAge,
      'to': story.age,
    });
    return Row(
      children: [
        _Face(
          role: story.role,
          age: story.age,
          size: 76,
          radius: 14,
          color: const Color(0xFFC4B5FD),
          pose: _faceOf(story),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Fit(tr('Life report card'), _style(25, FontWeight.w900, _navy)),
              const SizedBox(height: 3),
              _Fit(
                '$years · '
                '${switch (story.ending) {
                  LifeEnding.retired => tr('Retired'),
                  LifeEnding.health => tr('Died'),
                  LifeEnding.prison => tr('In prison'),
                  LifeEnding.outOfTime => tr('Out of time'),
                  LifeEnding.fallen => '',
                }}',
                _style(14, FontWeight.w800, _slate),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _grade(LifeGrade g) => DecoratedBox(
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: Color(0xFFE5DCC3), width: 1.2)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(g.subject, style: _style(16.5, FontWeight.w900, _navy)),
              _Fit(g.reason, _style(12.5, FontWeight.w700, _slate)),
            ],
          ),
        ),
        Text(
          tr(g.grade),
          style: _style(31, FontWeight.w900, _gradeColor(g.grade), 1),
        ),
      ],
    ),
  );
}

/// For someone who died in a war. Nobody grades that life: it says who and
/// what he left behind, and what he had no time for.
class LeftBehindCard extends StatelessWidget {
  const LeftBehindCard(this.story, {super.key});

  final LifeStory story;

  static const Color _paper = Color(0xFFF4F1EA);
  static const Color _quiet = Color(0xFF6B7280);
  static const Color _dark = Color(0xFF1F2937);

  @override
  Widget build(BuildContext context) => _Card(
    color: const Color(0xFF374151),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
      child: Column(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
              decoration: BoxDecoration(
                color: _paper,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      _Face(
                        role: story.role,
                        age: story.age,
                        size: 84,
                        radius: 14,
                        color: const Color(0xFFCBD5E1),
                        pose: _calm,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Fit(
                              tr('He was {age}.', {'age': story.age}),
                              _style(31, FontWeight.w900, _dark),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              tr('Sent to war.\nNobody asked him.'),
                              style: _style(14, FontWeight.w700, _quiet),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _list(tr('He left behind'), story.leftBehind),
                        const Divider(height: 1, color: Color(0xFFD6D0C4)),
                        _list(tr('He never got to'), story.neverGotTo),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 44, child: _Brand(Colors.white)),
        ],
      ),
    ),
  );

  Widget _list(String title, List<String> lines) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: _style(13, FontWeight.w800, _quiet)),
      const SizedBox(height: 3),
      for (final line in lines)
        _Fit(line, _style(17, FontWeight.w800, _dark, 1.28)),
    ],
  );
}
