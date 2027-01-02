// Draws the pictures a player can share at the end of a life, from whole
// lives played by the real rules. Run:
//   flutter test tool/life_cards_test.dart
// The pictures go to build/life_cards.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tap_to_freedom/domain/game_engine.dart';
import 'package:tap_to_freedom/domain/game_state.dart';
import 'package:tap_to_freedom/domain/life_event.dart';
import 'package:tap_to_freedom/domain/life_story.dart';
import 'package:tap_to_freedom/features/share/life_cards.dart';

import '../test/support/lives.dart';
import '../test/support/simulated_player.dart';

const _engine = GameEngine();

GameState _ended(GameState s, String flag) =>
    s.copyWith(story: s.story.copyWith(flags: {...s.story.flags, flag}));

GameState _war() {
  final player = SimulatedPlayer(tapsPerSecond: 3, scenario: 'war')
    ..playUntil(0.7);
  return _ended(player.state, fallenFlag);
}

GameState _prison() {
  final player = SimulatedPlayer(tapsPerSecond: 2)..playUntil(0.5);
  return _ended(
    player.state.copyWith(balance: -player.state.balance),
    prisonFlag,
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final sdk = Platform.environment['FLUTTER_ROOT'];
    for (final (family, path) in [
      ('Nunito', 'assets/fonts/Nunito.ttf'),
      (
        'MaterialIcons',
        '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ),
    ]) {
      final bytes = File(path).readAsBytesSync().buffer.asByteData();
      await (FontLoader(family)..addFont(Future.value(bytes))).load();
    }
  });

  final lives = <String, GameState Function()>{
    'work first': () => playLife(answer: workFirst, seed: 8, children: 2),
    'good father': () => playLife(answer: familyFirst, seed: 2, children: 4),
    'alone': () => playLife(
      answer: (e) =>
          e.choices.first.outcomes.any((o) => o.addFlag == partnerFlag)
          ? 1
          : null,
      tapsPerSecond: 1.2,
      children: 0,
    ),
    'war': _war,
    'prison': _prison,
  };
  for (final MapEntry(key: name, value: life) in lives.entries) {
    testWidgets(name, (tester) async {
      final story = LifeStory.of(life(), _engine);
      debugPrint(
        '$name: ${story.title} ${story.punchline} | ${story.best} | '
        '${story.worst} | ${story.moments.map((m) => '${m.age} ${m.text}')}',
      );
      tester.view
        ..physicalSize = lifeCardSize * lifeCardSharpness
        ..devicePixelRatio = lifeCardSharpness;
      addTearDown(tester.view.reset);
      for (final (i, card) in [
        HeadlineCard(story),
        WholeLifeCard(story),
        if (story.ending == LifeEnding.fallen)
          LeftBehindCard(story)
        else
          ReportCard(story),
      ].indexed) {
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            home: RepaintBoundary(key: const Key('card'), child: card),
          ),
        );
        final finder = find.byKey(const Key('card'));
        await tester.runAsync(
          () => precacheImage(lifeCardIcon, tester.element(finder)),
        );
        await tester.pump();
        final drawing = tester.renderObject<RenderRepaintBoundary>(finder);
        await tester.runAsync(() async {
          final image = await drawing.toImage(pixelRatio: lifeCardSharpness);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('build/life_cards/$name ${i + 1}.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(png!.buffer.asUint8List());
        });
      }
    });
  }
}
