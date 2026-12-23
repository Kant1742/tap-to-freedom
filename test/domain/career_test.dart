import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/domain/career.dart';

void main() {
  test('starts as Trainee-01', () {
    final p = careerPositionFor(0);
    expect(p.title, 'Trainee-01');
    expect(p.nextRole?.name, 'Junior');
    expect(p.upgradesToNextRole, 8);
  });

  test('moves to the next role after the last level', () {
    expect(careerPositionFor(7).title, 'Trainee-08');
    expect(careerPositionFor(8).title, 'Junior-01');
    expect(careerPositionFor(22).title, 'Junior-15');
    expect(careerPositionFor(23).title, 'Middle-01');
  });

  test('reaches Executive after every limited role', () {
    // 8 + 15 + 29 + 30 + 30 + 22 = 134 upgrades.
    expect(careerPositionFor(133).title, 'General Partner-22');
    final top = careerPositionFor(134);
    expect(top.title, 'Executive-01');
    expect(top.nextRole, isNull);
    expect(top.upgradesToNextRole, isNull);
    expect(careerPositionFor(134 + 1131).title, 'Executive-1132');
  });

  test('knows where each role is on the ladder', () {
    expect(roleIndexOf('Trainee'), 0);
    expect(roleIndexOf('Junior'), 1);
    expect(roleIndexOf('Middle'), 2);
  });

  test('with tiers, only options of the current role move it on', () {
    expect(careerPositionForTiers([7]).title, 'Trainee-08');
    expect(careerPositionForTiers([8]).title, 'Junior-01');
    // More Trainee options bought later do not count for Junior.
    expect(careerPositionForTiers([60, 0]).title, 'Junior-01');
    expect(careerPositionForTiers([8, 14]).title, 'Junior-15');
    expect(careerPositionForTiers([8, 15]).title, 'Middle-01');
    // Junior options bought early wait until Junior is reached.
    expect(careerPositionForTiers([5, 15]).title, 'Trainee-06');
  });
}
