import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tap_to_freedom/app/app.dart';
import 'package:tap_to_freedom/application/game_controller.dart';
import 'package:tap_to_freedom/application/share.dart';
import 'package:tap_to_freedom/domain/child.dart';
import 'package:tap_to_freedom/domain/game_engine.dart';
import 'package:tap_to_freedom/domain/game_state.dart';
import 'package:tap_to_freedom/domain/life_deeds.dart';
import 'package:tap_to_freedom/domain/life_event.dart';
import 'package:tap_to_freedom/domain/life_story.dart';
import 'package:tap_to_freedom/domain/money.dart';
import 'package:tap_to_freedom/domain/story_state.dart';
import 'package:tap_to_freedom/features/play/widgets/work_area.dart';
import 'package:tap_to_freedom/features/share/life_cards.dart';

import '../support/lives.dart';

/// The pictures of a finished life, with the real font: nothing may run out
/// of its box, and the one in view is shared.
void main() {
  const engine = GameEngine();
  final finished = playLife(answer: workFirst, retireAt: 50);

  setUpAll(() async {
    final font = File('assets/fonts/Nunito.ttf').readAsBytesSync();
    await (FontLoader(
      'Nunito',
    )..addFont(Future.value(font.buffer.asByteData()))).load();
  });

  Future<void> open(
    WidgetTester tester,
    GameState life, {
    SharePicture? share,
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = const Size(640, 1136)
      ..devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialGameProvider.overrideWithValue(life),
          welcomeEnabledProvider.overrideWithValue(false),
          idleMotionProvider.overrideWithValue(false),
          if (share != null) sharePictureProvider.overrideWithValue(share),
        ],
        child: const TapToFreedomApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(const Key('share-life')));
    await tester.pumpAndSettle();
  }

  Future<void> swipe(WidgetTester tester) async {
    await tester.fling(
      find.byKey(const Key('life-cards')),
      const Offset(-200, 0),
      800,
    );
    await tester.pumpAndSettle();
  }

  Future<void> share(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('share-picture')));
    // Drawing the picture needs real time.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('three pictures, and the one in view is shared', (tester) async {
    final shared = <Uint8List>[];
    await open(
      tester,
      finished,
      share: (png, {required text, from}) async {
        expect(text, 'My life in Tap to Freedom');
        expect(from, isNotNull);
        shared.add(png);
        return true;
      },
    );
    expect(find.byType(HeadlineCard), findsOneWidget);
    await share(tester);
    await swipe(tester);
    expect(find.byType(WholeLifeCard), findsOneWidget);
    await swipe(tester);
    expect(find.byType(ReportCard), findsOneWidget);
    await share(tester);
    expect(shared, hasLength(2));
    expect(shared.first, isNot(shared.last));
    // 1080 x 1350, as the PNG itself says.
    final size = ByteData.sublistView(shared.first);
    expect((size.getUint32(16), size.getUint32(20)), (1080, 1350));
    expect(find.byKey(const Key('share-failed')), findsNothing);
    await tester.tap(find.byKey(const Key('share-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('new-life')), findsOneWidget);
  });

  testWidgets('says so when sharing did not work', (tester) async {
    await open(
      tester,
      finished,
      share: (_, {required text, from}) async => false,
      textScale: 1.6,
    );
    await share(tester);
    expect(find.byKey(const Key('share-failed')), findsOneWidget);
  });

  testWidgets('a life that ended in a war gets no grades', (tester) async {
    final fresh = engine.newGame(scenario: 'war');
    await open(
      tester,
      fresh.copyWith(
        story: fresh.story.copyWith(flags: {...fresh.story.flags, fallenFlag}),
      ),
    );
    await swipe(tester);
    await swipe(tester);
    expect(find.byType(LeftBehindCard), findsOneWidget);
    expect(find.byType(ReportCard), findsNothing);
  });

  testWidgets('every moment of a life fits into its line', (tester) async {
    tester.view
      ..physicalSize = lifeCardSize
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final fresh = engine.newGame();
    const daughter = Child(name: 'Mia', isGirl: true);
    for (final (event, choice, outcome) in lifeDeeds.keys) {
      for (final about in [0, 1, 2]) {
        final story = LifeStory.of(
          fresh.copyWith(
            balance: const Money.dollars(888880000),
            elapsedMinutes: engine.minutesToAge(fresh, 65),
            story: StoryState(
              retired: true,
              flags: const {partnerFlag, kidsFlag},
              children: const [daughter, daughter, daughter],
              years: const [(age: 18, role: 0, worthCents: 88888000000)],
              answers: [
                (
                  event: event,
                  choice: choice,
                  outcome: outcome ?? 0,
                  minute: engine.minutesToAge(fresh, 40),
                  child: about,
                ),
              ],
            ),
          ),
          engine,
        );
        await tester.pumpWidget(MaterialApp(home: WholeLifeCard(story)));
        for (final text in tester.renderObjectList<RenderParagraph>(
          find.byType(RichText),
        )) {
          expect(
            text.didExceedMaxLines,
            isFalse,
            reason: text.text.toPlainText(),
          );
        }
      }
    }
  });
}
