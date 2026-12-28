import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/application/tap_sound_mix.dart';

void main() {
  const variants = 6;
  const tapGap = Duration(milliseconds: 150);

  TapSoundMix newMix() => TapSoundMix(variants: variants, random: Random(1));

  test('never plays the same sound twice in a row, and uses them all', () {
    final mix = newMix();
    final played = [
      for (var i = 0; i < 500; i++) mix.next(tapGap * i)!.variant,
    ];

    for (var i = 1; i < played.length; i++) {
      expect(played[i], isNot(played[i - 1]));
    }
    expect(played.toSet(), {for (var i = 0; i < variants; i++) i});
  });

  test('gets quieter over a long stretch, but never silent', () {
    final mix = newMix();
    final volumes = [
      for (var i = 0; i < 200; i++) mix.next(tapGap * i)!.volume,
    ];

    expect(volumes.first, TapSoundMix.fullVolume);
    for (var i = 1; i < volumes.length; i++) {
      expect(volumes[i], lessThanOrEqualTo(volumes[i - 1]));
    }
    expect(volumes.last, closeTo(TapSoundMix.settledVolume, 1e-9));
  });

  test('a rest brings the full volume back, a short pause does not', () {
    final mix = newMix();
    var now = Duration.zero;
    for (var i = 0; i < 100; i++) {
      mix.next(now += tapGap);
    }

    now += TapSoundMix.restAfter;
    expect(mix.next(now)!.volume, closeTo(TapSoundMix.settledVolume, 1e-9));
    now += TapSoundMix.restAfter + TapSoundMix.recovery;
    expect(mix.next(now)!.volume, closeTo(TapSoundMix.fullVolume, 1e-9));
  });

  test('taps at almost the same moment share one sound', () {
    final mix = newMix();
    expect(mix.next(Duration.zero), isNotNull);
    expect(mix.next(TapSoundMix.minGap ~/ 2), isNull);
    expect(mix.next(TapSoundMix.minGap), isNotNull);
  });

  test('every tap sound is in the app', () {
    for (var i = 1; i <= variants; i++) {
      expect(File('assets/sounds/tap_$i.wav').existsSync(), isTrue);
    }
  });
}
