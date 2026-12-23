// ignore_for_file: avoid_print
// Plays whole lives with a simulated player and prints how fast things
// happen, in real time. Run:
//   dart run tool/balance_sim.dart [taps per second] [seed] [nobuy]
import 'package:tap_to_freedom/domain/career.dart';
import 'package:tap_to_freedom/domain/life.dart';

import '../test/support/simulated_player.dart';

void main(List<String> args) {
  final player = SimulatedPlayer(
    tapsPerSecond: args.isNotEmpty ? double.parse(args[0]) : 1.2,
    seed: args.length > 1 ? int.parse(args[1]) : 1,
    buys: !args.contains('nobuy'),
  )..playUntil(20);
  final e = player.engine;
  final s = player.state;
  String at(double? minute) =>
      minute == null ? 'never' : '${minute.toStringAsFixed(1)} min';

  print('${player.tapsPerSecond} taps a second, buys: ${player.buys}');
  for (final role in careerLadder) {
    print('  ${role.name.padRight(16)} ${at(player.firstTime(role.name))}');
  }
  print('  first debt ${at(player.debtAt)}, free ${at(player.freeAt)}');
  print(
    '  ${s.isOver ? 'died' : 'stopped'} at age ${e.ageYears(s)} after '
    '${(player.minute / 60).toStringAsFixed(1)} h: tap '
    '${e.ratePerClick(s).format()}, spending ${e.spendingPerDay(s).format()} '
    'a day, passive ${e.passiveIncomePerDay(s).format()}, net worth '
    '${e.netWorth(s).formatCompact()}, happiness '
    '${s.life.happiness ~/ lifePoint}, health ${s.life.health ~/ lifePoint}',
  );
  print('  from-to (min)   purchases  first times  longest wait for one');
  for (final (from, to) in const [
    (0, 60),
    (60, 180),
    (180, 360),
    (360, 720),
    (720, 1200),
  ]) {
    bool within(double m) => m >= from && m < to;
    final times = [
      from.toDouble(),
      ...player.firsts.map((f) => f.minute).where(within),
      to.toDouble(),
    ];
    var longest = 0.0;
    for (var i = 1; i < times.length; i++) {
      if (times[i] - times[i - 1] > longest) longest = times[i] - times[i - 1];
    }
    print(
      '  ${'$from-$to'.padRight(15)} '
      '${'${player.purchases.where(within).length}'.padRight(10)} '
      '${'${times.length - 2}'.padRight(12)} ${longest.toStringAsFixed(0)} min',
    );
  }
  print(
    player.firsts
        .map((f) => '${f.minute.toStringAsFixed(0)}:${f.what}')
        .join('  '),
  );
}
