import 'dart:math' as math;

/// Decides how each tap sounds, so that long tapping stays pleasant: never
/// the same sound twice in a row, and quieter the longer the player keeps
/// tapping. A short rest brings the full volume back.
final class TapSoundMix {
  TapSoundMix({required this.variants, math.Random? random})
    : assert(variants > 1, 'One sound would repeat'),
      _random = random ?? math.Random();

  /// How many different tap sounds there are.
  final int variants;
  final math.Random _random;

  /// Taps closer together than this share one sound; more would blur into a
  /// buzz.
  static const Duration minGap = Duration(milliseconds: 80);

  /// Tapping with pauses up to this long counts as one stretch.
  static const Duration restAfter = Duration(seconds: 1);

  /// How long a rest, beyond [restAfter], brings back the full volume.
  static const Duration recovery = Duration(seconds: 3);

  /// Sounds in one stretch until it is at its quietest.
  static const int soundsToSettle = 40;

  static const double fullVolume = 0.9;
  static const double settledVolume = 0.45;

  Duration? _last;
  int _lastVariant = -1;

  /// 0 is fresh, 1 is settled at the quietest.
  double _settled = 0;

  /// The sound for a tap at [now], a time that only moves forward, or null
  /// when it comes too soon after the last sound.
  ({int variant, double volume})? next(Duration now) {
    final last = _last;
    if (last != null) {
      final gap = now - last;
      if (gap < minGap) return null;
      if (gap > restAfter) {
        final rest = (gap - restAfter).inMicroseconds / recovery.inMicroseconds;
        _settled = math.max(0, _settled - rest);
      }
    }
    _last = now;

    var variant = _random.nextInt(variants);
    if (variant == _lastVariant) {
      variant = (variant + 1 + _random.nextInt(variants - 1)) % variants;
    }
    _lastVariant = variant;

    final volume = fullVolume + (settledVolume - fullVolume) * _settled;
    _settled = math.min(1, _settled + 1 / soundsToSettle);
    return (variant: variant, volume: volume);
  }
}
