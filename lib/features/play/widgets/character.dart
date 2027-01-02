import 'package:flutter/widgets.dart';

import 'character/character_look.dart';
import 'character/character_motion.dart';
import 'character/character_painter.dart';
import 'character/character_pose.dart';
import 'character/moving_character_painter.dart';
import '../../../l10n/tr.dart';

/// The player's character, drawn in code. The look changes with the career
/// role, so a promotion is visible at a glance.
class Character extends StatelessWidget {
  const Character({
    required this.role,
    this.size = 140,
    this.cheering = false,
    this.motion,
    super.key,
  });

  final String role;

  /// The height, and also the width kept free for the character.
  final double size;

  /// Arms up, eyes closed with joy and a big open smile.
  final bool cheering;

  /// Moves the character; left out, it stands still.
  final CharacterMotion? motion;

  @override
  Widget build(BuildContext context) {
    final look = CharacterLook.of(role);
    return Semantics(
      label: tr('Your character, dressed as a {role}', {'role': role}),
      child: CustomPaint(
        size: Size(size, size),
        painter: switch (motion) {
          final motion? => MovingCharacterPainter(motion),
          null => CharacterPainter(
            look: look,
            pose: cheering ? CharacterPose.cheer : CharacterPose.idleFor(look),
          ),
        },
      ),
    );
  }
}
