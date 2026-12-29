import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/features/play/widgets/character/character_look.dart';
import 'package:tap_to_freedom/features/play/widgets/character/character_motion.dart';

void main() {
  final trainee = CharacterLook.of('Trainee');
  final junior = CharacterLook.of('Junior');

  CharacterMotion motion({bool idle = true}) =>
      CharacterMotion(look: trainee, random: Random(1))..idleMotion = idle;

  void run(CharacterMotion m, double seconds) {
    for (var t = 0.0; t < seconds; t += 1 / 60) {
      m.advance(1 / 60);
    }
  }

  test('a tap bounces in the knees and leaves the arms hanging', () {
    final m = motion()..tap();
    final hanging = m.pose.rightArm.shoulder;
    var lowest = 0.0;
    for (var i = 0; i < 30; i++) {
      m.advance(1 / 60);
      lowest = max(lowest, m.pose.crouch);
      expect(m.pose.rightArm.shoulder, closeTo(hanging, 0.05));
      expect(m.pose.leftArm.shoulder, closeTo(hanging, 0.05));
    }
    expect(lowest, inInclusiveRange(1.5, 8));
    expect(m.pose.lift, 0);
  });

  test('fast tapping makes it hop', () {
    final m = motion();
    var highest = 0.0;
    for (var i = 0; i < 120; i++) {
      if (i % 9 == 0) m.tap();
      m.advance(1 / 60);
      highest = max(highest, m.pose.lift);
    }
    expect(highest, inInclusiveRange(3, 12));
  });

  test('comes to rest after a tap when it may not move by itself', () {
    final m = motion(idle: false)..tap();
    expect(m.isAtRest, isFalse);
    run(m, 4);
    expect(m.isAtRest, isTrue);
  });

  test('a minute of very fast tapping stays within bounds', () {
    final m = motion();
    for (var i = 0; i < 60 * 15; i++) {
      m.tap();
      m.advance(1 / 15);
      expect(m.sparks, isEmpty);
      expect(m.pose.lift, inInclusiveRange(0, 12));
      expect(m.pose.crouch, inInclusiveRange(-3, 30));
      expect(m.pose.lean.abs(), lessThan(0.4));
    }
  });

  test('a promotion turns into the new clothes, jumps and ends', () {
    final m = motion()..cheer(junior);
    expect(m.look, trainee);
    var highest = 0.0;
    for (var i = 0; i < 60; i++) {
      m.advance(1 / 60);
      highest = max(highest, m.pose.lift);
    }
    expect(m.look, junior);
    expect(highest, greaterThan(25));
    run(m, 1.1);
    expect(m.isCheering, isFalse);
    expect(m.pose.lift, 0);
  });

  test('two promotions in a row end in the latest clothes', () {
    final m = motion()..cheer(junior);
    run(m, 0.1);
    m.cheer(CharacterLook.of('Middle'));
    run(m, 3);
    expect(m.look, CharacterLook.of('Middle'));
  });

  test('drinks its coffee with the cup at the mouth and closed eyes', () {
    final m = CharacterMotion(
      look: CharacterLook.of('Middle'),
      random: Random(1),
    );
    var sips = 0;
    for (var i = 0; i < 60 * 60; i++) {
      m.advance(1 / 60);
      final pose = m.pose;
      if (pose.sip < 0.95) continue;
      sips++;
      expect(pose.cupTilt, greaterThan(0.8));
      expect(pose.eyesOpen, lessThan(0.1));
      // The hand is next to the mouth, which is about 163 above the floor.
      expect(pose.handAt(1).dx, inInclusiveRange(12, 40));
      expect(pose.handAt(1).dy, closeTo(-152, 14));
    }
    expect(sips, greaterThan(30));
  });

  test('arms and head never jump, whatever happens in whatever order', () {
    final random = Random(7);
    final roles = ['Trainee', 'Junior', 'Middle', 'Senior', 'Executive'];
    for (final role in roles) {
      final m = CharacterMotion(
        look: CharacterLook.of(role),
        random: Random(2),
      );
      var before = m.pose;
      for (var i = 0; i < 60 * 60; i++) {
        if (random.nextInt(12) == 0 && i % 600 < 300) m.tap();
        if (random.nextInt(400) == 0) m.proud();
        if (random.nextInt(900) == 0) m.cheer(CharacterLook.of(role));
        if (random.nextInt(500) == 0) {
          m.feel(CharacterMood.values[random.nextInt(4)]);
        }
        m.advance(1 / 60);
        final now = m.pose;
        for (final side in const [-1, 1]) {
          expect(
            (now.handAt(side) - before.handAt(side)).distance,
            lessThan(60),
            reason: '$role, hand $side, frame $i',
          );
        }
        expect((now.headTilt - before.headTilt).abs(), lessThan(0.08));
        expect((now.lift - before.lift).abs(), lessThan(8));
        before = now;
      }
    }
  });

  test('sleeps with closed eyes', () {
    final m = motion()..feel(CharacterMood.asleep);
    run(m, 2);
    expect(m.pose.eyesOpen, closeTo(0, 0.01));
    expect(m.sparks.any((s) => s.kind == SparkKind.sleep), isTrue);
  });
}
