import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/domain/career.dart';
import 'package:tap_to_freedom/features/play/widgets/character/character_look.dart';
import 'package:tap_to_freedom/features/play/widgets/character/character_painter.dart';
import 'package:tap_to_freedom/features/play/widgets/character/character_pose.dart';

void main() {
  const brown = Color(0xFF5B3426);

  /// How many pixels have about the [color], from the forehead up.
  Future<int> count(CharacterLook look, Color color) async {
    final recorder = PictureRecorder();
    CharacterPainter(
      look: look,
      pose: CharacterPose.idleFor(look),
    ).paint(Canvas(recorder), const Size(200, 200));
    final image = await recorder.endRecording().toImage(200, 60);
    final bytes = (await image.toByteData())!.buffer.asUint8List();
    image.dispose();
    var found = 0;
    for (var i = 0; i < bytes.length; i += 4) {
      final off =
          (bytes[i] - color.r * 255).abs() +
          (bytes[i + 1] - color.g * 255).abs() +
          (bytes[i + 2] - color.b * 255).abs();
      if (bytes[i + 3] == 255 && off < 12) found++;
    }
    return found;
  }

  test('the clothes and the cut stay the same with every age', () {
    for (final role in careerLadder) {
      final usual = CharacterLook.of(role.name);
      final old = CharacterLook.of(role.name, age: 70);
      expect(old.age, 70);
      expect(old.hair, usual.hair);
      expect(old.top, usual.top);
      expect(old.tie, usual.tie);
      expect(old.glasses, usual.glasses);
      expect(CharacterLook.of(role.name, age: usual.age), same(usual));
    }
  });

  testWidgets('brown hair goes back after 40 and is all silver in old age', (
    tester,
  ) async {
    await tester.runAsync(() async {
      for (final role in careerLadder) {
        Future<int> at(int age) =>
            count(CharacterLook.of(role.name, age: age), brown);
        final (young, before, older, old) = (
          await at(30),
          await at(38),
          await at(46),
          await at(70),
        );
        expect(young, greaterThan(200), reason: role.name);
        expect(before, closeTo(young, young * 0.1), reason: role.name);
        expect(older, lessThan(young * 0.9), reason: role.name);
        // Not counting an odd pixel of an edge.
        expect(old, lessThan(10), reason: role.name);
      }
    });
  });

  testWidgets('every age of every role can be drawn', (tester) async {
    for (final role in careerLadder) {
      for (var age = 18; age <= 110; age++) {
        final look = CharacterLook.of(role.name, age: age);
        final recorder = PictureRecorder();
        CharacterPainter(
          look: look,
          pose: CharacterPose.idleFor(look),
        ).paint(Canvas(recorder), const Size(200, 200));
        recorder.endRecording().dispose();
      }
    }
  });
}
