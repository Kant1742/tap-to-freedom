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

  int bills(CharacterMotion m) =>
      m.sparks.where((s) => s.kind == SparkKind.bill).length;

  test('a tap throws a banknote with one hand, the next with the other', () {
    final m = motion()..tap();
    final resting = m.pose.rightHand.dy;
    run(m, 0.1);
    expect(bills(m), 1);
    expect(m.pose.rightHand.dy, lessThan(resting - 40));
    expect(m.pose.leftHand.dy, closeTo(resting, 8));

    run(m, 1);
    m.tap();
    run(m, 0.1);
    expect(m.pose.leftHand.dy, lessThan(resting - 40));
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
      expect(bills(m), lessThanOrEqualTo(14));
      expect(m.pose.lift, inInclusiveRange(0, 20));
      expect(m.pose.crouch, inInclusiveRange(-3, 30));
      expect(m.pose.lean.abs(), lessThan(0.4));
    }
  });

  test('a promotion turns into the new clothes, jumps and ends', () {
    final m = motion()..cheer(junior);
    expect(m.look, trainee);
    run(m, 0.35);
    expect(m.look, junior);
    var highest = 0.0;
    for (var i = 0; i < 60; i++) {
      m.advance(1 / 60);
      highest = max(highest, m.pose.lift);
    }
    expect(highest, greaterThan(30));
    run(m, 1);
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

  test('sleeps with closed eyes', () {
    final m = motion()..feel(CharacterMood.asleep);
    run(m, 2);
    expect(m.pose.eyesOpen, closeTo(0, 0.01));
    expect(m.sparks.any((s) => s.kind == SparkKind.sleep), isTrue);
  });
}
