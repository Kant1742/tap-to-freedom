import 'dart:math' as math;

/// What the player hears when tapping. The names are saved on the phone, so
/// do not rename them.
enum TapSound {
  original('Original', 'A coin for every tap'),
  marimbaBass('Marimba with bass', 'A melody on wood, one note per tap'),
  ticks('Light ticks', 'A small, quiet tick for every tap'),
  longTune('Long tune', 'A longer melody, one note per tap'),
  musicBox('Music box', 'A different glassy note every tap');

  const TapSound(this.label, this.description);

  final String label;
  final String description;

  /// The sound saved as [name], or null when there is none.
  static TapSound? saved(String? name) => switch (name) {
    // What [ticks] was called at first, with a coin on every tenth tap.
    'everyTenth' => ticks,
    _ => values.asNameMap()[name],
  };
}

/// Decides which note each tap plays. Melodies go on where they stopped, so
/// tapping slowly plays them too.
final class TapNotes {
  TapNotes([math.Random? random]) : _random = random ?? math.Random();

  final math.Random _random;

  /// Taps closer together than this share one sound: the ear cannot tell
  /// them apart, and the phone does less work.
  static const Duration minGap = Duration(milliseconds: 45);

  static const String coin = 'coin';

  /// Four chords of eight notes. Numbers are MIDI numbers; 72 is the C above
  /// middle C.
  static const List<int> _melody = [
    72, 76, 79, 84, 79, 76, 79, 84, // C
    71, 74, 79, 83, 79, 74, 79, 83, // G
    69, 72, 76, 81, 76, 72, 76, 81, // A minor
    77, 81, 84, 89, 84, 81, 86, 83, // F, leading back to C
  ];

  /// The deep note under each chord, on its first and fifth tap.
  static const List<int> _bass = [60, 55, 57, 53];

  /// Twelve chords, each played in one of three patterns.
  static const List<int> _longMelody = [
    72, 76, 79, 84, 79, 76, 79, 84, // C
    71, 74, 79, 83, 79, 74, 79, 83, // G
    81, 76, 72, 76, 69, 72, 76, 72, // A minor
    71, 76, 79, 83, 79, 76, 79, 83, // E minor
    72, 81, 77, 84, 81, 84, 77, 81, // F
    84, 79, 76, 79, 72, 76, 79, 76, // C
    74, 77, 81, 86, 81, 77, 81, 86, // D minor
    71, 79, 74, 83, 79, 83, 74, 79, // G
    81, 76, 72, 76, 69, 72, 76, 72, // A minor
    72, 81, 77, 84, 81, 84, 77, 81, // F
    74, 79, 83, 86, 83, 79, 83, 86, // G
    84, 79, 76, 79, 72, 76, 79, 76, // C
  ];

  static const List<int> _musicBox = [72, 74, 76, 79, 81, 84, 86, 88, 91, 93];
  static const int _ticks = 4;

  Duration? _last;
  TapSound? _sound;
  int _step = 0;
  int _pick = -1;

  /// Every file [sound] can play, from the sounds folder, without `.wav`.
  static Set<String> files(TapSound sound) => switch (sound) {
    TapSound.original => {coin},
    TapSound.marimbaBass => {
      for (var i = 0; i < _melody.length; i++) _marimba(i),
    },
    TapSound.ticks => {for (var i = 0; i < _ticks; i++) _tick(i)},
    TapSound.longTune => {for (final note in _longMelody) 'taps/tune_$note'},
    TapSound.musicBox => {for (final note in _musicBox) 'taps/box_$note'},
  };

  /// The file to play for a tap at [now], a time that only moves forward.
  /// Null when it comes too soon after the last one.
  String? next(Duration now, TapSound sound) {
    if (sound != _sound) {
      _sound = sound;
      _step = 0;
      _pick = -1;
    }
    final last = _last;
    if (last != null && now - last < minGap) return null;
    _last = now;
    final step = _step++;
    return switch (sound) {
      TapSound.original => coin,
      TapSound.marimbaBass => _marimba(step % _melody.length),
      TapSound.ticks => _tick(_other(_ticks)),
      TapSound.longTune =>
        'taps/tune_${_longMelody[step % _longMelody.length]}',
      TapSound.musicBox => 'taps/box_${_musicBox[_other(_musicBox.length)]}',
    };
  }

  static String _marimba(int step) => step % 4 == 0
      ? 'taps/marimba_${_melody[step]}_${_bass[step ~/ 8]}'
      : 'taps/marimba_${_melody[step]}';

  static String _tick(int i) => 'taps/tick_${i + 1}';

  /// A random number below [count], never the same twice in a row.
  int _other(int count) {
    var pick = _random.nextInt(count);
    if (pick == _pick) pick = (pick + 1 + _random.nextInt(count - 1)) % count;
    return _pick = pick;
  }
}
