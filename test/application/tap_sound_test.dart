import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:tap_to_freedom/application/settings.dart';
import 'package:tap_to_freedom/application/tap_sound.dart';

void main() {
  const tapGap = Duration(milliseconds: 150);

  List<String> play(TapSound sound, int taps) {
    final notes = TapNotes(Random(1));
    return [for (var i = 0; i < taps; i++) notes.next(tapGap * i, sound)!];
  }

  test('every file a tap can play is in the app, and none is left over', () {
    final used = {for (final s in TapSound.values) ...TapNotes.files(s)};
    for (final sound in TapSound.values) {
      expect(play(sound, 400).toSet(), TapNotes.files(sound));
    }
    for (final file in used) {
      expect(File('assets/sounds/$file.wav').existsSync(), isTrue);
    }
    final notes = {
      for (final f in Directory('assets/sounds/taps').listSync())
        'taps/${f.uri.pathSegments.last.replaceAll('.wav', '')}',
    };
    expect(notes, used.difference({TapNotes.coin}));
  });

  test('the original is the same coin every time', () {
    expect(play(TapSound.original, 5), List.filled(5, 'coin'));
  });

  test('marimba with bass repeats after 32 taps, bass on every fourth', () {
    final played = play(TapSound.marimbaBass, 64);
    expect(played.sublist(32), played.sublist(0, 32));
    expect(played.take(5), [
      'taps/marimba_72_60',
      'taps/marimba_76',
      'taps/marimba_79',
      'taps/marimba_84',
      'taps/marimba_79_60',
    ]);
  });

  test('light ticks are all ticks, never the same twice in a row', () {
    final played = play(TapSound.ticks, 100);
    for (var i = 0; i < played.length; i++) {
      expect(played[i], startsWith('taps/tick_'));
      if (i > 0) expect(played[i], isNot(played[i - 1]));
    }
  });

  test('the long tune repeats after 96 taps', () {
    final played = play(TapSound.longTune, 192);
    expect(played.sublist(96), played.sublist(0, 96));
    expect(played.sublist(32, 64), isNot(played.sublist(0, 32)));
  });

  test('the music box never plays a note twice in a row', () {
    final played = play(TapSound.musicBox, 300);
    for (var i = 1; i < played.length; i++) {
      expect(played[i], isNot(played[i - 1]));
    }
  });

  test('taps at almost the same moment share one sound', () {
    final notes = TapNotes();
    expect(notes.next(Duration.zero, TapSound.longTune), isNotNull);
    expect(notes.next(TapNotes.minGap ~/ 2, TapSound.longTune), isNull);
    expect(notes.next(TapNotes.minGap, TapSound.longTune), isNotNull);
  });

  test(
    'a choice saved under the old name of light ticks still counts',
    () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({'tap_sound': 'everyTenth'});
      expect(
        (await PreferencesSettingsStore().load()).tapSound,
        TapSound.ticks,
      );
    },
  );

  test('the choice is kept on the phone, and missing until made', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({'sound': true});
    final store = PreferencesSettingsStore();
    expect((await store.load()).tapSound, isNull);
    await store.save(const AppSettings(tapSound: TapSound.musicBox));
    expect(
      (await PreferencesSettingsStore().load()).tapSound,
      TapSound.musicBox,
    );
  });
}
