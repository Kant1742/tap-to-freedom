import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tap_to_freedom/app/app.dart';
import 'package:tap_to_freedom/application/game_controller.dart';
import 'package:tap_to_freedom/application/settings.dart';
import 'package:tap_to_freedom/domain/child.dart';
import 'package:tap_to_freedom/domain/game_engine.dart';
import 'package:tap_to_freedom/domain/story_rules.dart';
import 'package:tap_to_freedom/domain/game_state.dart';
import 'package:tap_to_freedom/domain/life_event.dart';
import 'package:tap_to_freedom/domain/money.dart';
import 'package:tap_to_freedom/features/play/away_message.dart';
import 'package:tap_to_freedom/features/play/danger_warning.dart';
import 'package:tap_to_freedom/features/play/life_event_dialog.dart';
import 'package:tap_to_freedom/features/play/lifestyle_creep.dart';
import 'package:tap_to_freedom/features/play/panel/panel_row.dart';
import 'package:tap_to_freedom/features/play/play_screen.dart';
import 'package:tap_to_freedom/features/play/widgets/work_area.dart';
import 'package:tap_to_freedom/l10n/tr.dart';

import '../support/simulated_player.dart';

/// The real game on the smallest phone, with the real font: nothing may run
/// out of its box (a test fails by itself when something does).
void main() {
  const engine = GameEngine();
  final rich = (SimulatedPlayer(
    tapsPerSecond: 3,
    seed: 1,
  )..playUntil(0.9)).state;

  setUpAll(() async {
    final font = File('assets/fonts/Nunito.ttf').readAsBytesSync();
    final loader = FontLoader('Nunito')
      ..addFont(Future.value(font.buffer.asByteData()));
    await loader.load();
  });

  Future<void> start(
    WidgetTester tester,
    GameState s,
    double scale, {
    AppLanguage language = AppLanguage.english,
  }) async {
    tester.view
      ..physicalSize = const Size(640, 1136)
      ..devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(() => appLanguage = AppLanguage.english);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialGameProvider.overrideWithValue(s),
          welcomeEnabledProvider.overrideWithValue(false),
          idleMotionProvider.overrideWithValue(false),
          tickIntervalProvider.overrideWithValue(const Duration(days: 9)),
          phoneLanguageProvider.overrideWithValue(language),
        ],
        child: const TapToFreedomApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// In Russian, no text on the screen may still be English.
  void expectTranslated() {
    if (appLanguage == AppLanguage.english) return;
    final names = RegExp('Tap to Freedom|ETF|MBA|Emma');
    for (final widget in find.byType(RichText).evaluate()) {
      final text = (widget.widget as RichText).text.toPlainText();
      expect(text.replaceAll(names, ''), isNot(matches(RegExp('[A-Za-z]{2}'))));
    }
  }

  for (final (language, scale) in [
    (AppLanguage.english, 1.0),
    (AppLanguage.english, 1.3),
    (AppLanguage.russian, 1.0),
    (AppLanguage.russian, 1.3),
  ]) {
    final look = '${language.code}, text x$scale';

    testWidgets('every row and its window fit, $look', (tester) async {
      await start(tester, rich, scale, language: language);
      for (final tab in ['work', 'money', 'life', 'skills', 'profile']) {
        await tester.tap(find.byKey(Key('tab-$tab')));
        await tester.pump();
        for (var i = 0; i < 3; i++) {
          final section = find.byKey(Key('section-$i'));
          if (section.evaluate().isEmpty) {
            if (i > 0) break;
          } else {
            await tester.tap(section);
          }
          await settle(tester);
          expectTranslated();
          final rows = tester.widgetList<PanelRow>(find.byType(PanelRow));
          for (final row in rows.toList()) {
            if (row.onTap == null) continue;
            row.onTap!();
            await settle(tester);
            expectTranslated();
            final close = find.byKey(const Key('details-close'));
            if (close.evaluate().isNotEmpty) {
              expect(close.hitTestable(), findsOneWidget, reason: row.title);
            }
            tester.state<NavigatorState>(find.byType(Navigator).first).pop();
            await settle(tester);
          }
        }
      }
    });

    testWidgets('the longest warnings fit, $look', (tester) async {
      await start(tester, rich, scale, language: language);
      final context = tester.element(find.byType(PlayScreen));
      for (final show in [
        for (final role in ['Senior', 'Partner', 'Executive'])
          () => showLifestyleCreep(context, role),
        () => showDialog<void>(
          context: context,
          builder: (_) => const DebtWarning(),
        ),
        () => showDialog<void>(
          context: context,
          builder: (_) => const GoalWarning(),
        ),
        () => showDialog<void>(
          context: context,
          builder: (_) => const DebtSaleMessage(
            DebtSale(
              sold: Money.dollars(1234567),
              debt: Money.dollars(1100000),
              fine: Money.dollars(110000),
              left: Money.dollars(24567),
            ),
          ),
        ),
        // The events with the longest text and answers: of all, of those that
        // warn they may come back, and the one with an offer.
        for (final events in [
          engine.config.events,
          engine.config.events.where((e) => e.mayComeBack),
          engine.config.events.where((e) => e.needsBusiness),
        ])
          () => showDialog<void>(
            context: context,
            builder: (_) => LifeEventDialog(
              event: events.reduce((a, b) {
                int size(LifeEventSpec e) => e.choices.fold(
                  e.title.length + e.text.length,
                  (sum, c) => sum + c.label.length,
                );
                return size(a) >= size(b) ? a : b;
              }),
            ),
          ),
        for (final visit in [1, 2])
          () => showDialog<void>(
            context: context,
            builder: (_) => WelcomeBackWindow(
              report: AwayReport(
                realSeconds: 3 * 3600,
                interest: const Money.dollars(1234567),
                capped: true,
                visit: visit,
                lastVisitEarned: const Money.dollars(98765432),
              ),
            ),
          ),
      ]) {
        unawaited(show());
        await settle(tester);
        expectTranslated();
        Navigator.of(context).pop();
        await settle(tester);
      }
    });
  }

  testWidgets('a newborn gets its name from the player', (tester) async {
    await start(
      tester,
      rich.copyWith(
        story: rich.story.copyWith(
          pendingEvent: childEventId,
          flags: {partnerFlag},
        ),
      ),
      1.3,
    );
    await tester.tap(find.byKey(const Key('life-event')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('event-choice-0')));
    await settle(tester);
    // Happy, even if it costs energy.
    expect(find.text('Hello, little one!'), findsOneWidget);
    await tester.tap(find.byKey(const Key('event-done')));
    await settle(tester);
    expect(find.byKey(const Key('name-child-window')), findsOneWidget);
    // The achievement for a family waits until the name is chosen.
    expect(find.byKey(const Key('achievement-window')), findsNothing);
    // The keyboard takes half of the screen.
    tester.view.viewInsets = const FakeViewPadding(bottom: 500);
    await settle(tester);
    await tester.tap(find.byKey(const Key('another-name')));
    await tester.enterText(find.byKey(const Key('child-name')), '');
    await settle(tester);
    await tester.tap(find.byKey(const Key('name-child-done')));
    await settle(tester);
    expect(find.byKey(const Key('name-child-window')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('child-name')),
      'Maximiliana W',
    );
    await settle(tester);
    await tester.tap(find.byKey(const Key('name-child-done')));
    await settle(tester);
    expect(find.byKey(const Key('name-child-window')), findsNothing);
    expect(find.byKey(const Key('name-child-pill')), findsNothing);
    expect(find.text('Full house'), findsOneWidget);
    final game = ProviderScope.containerOf(
      tester.element(find.byType(PlayScreen)),
    ).read(gameControllerProvider);
    expect(game.story.children.single.name, 'Maximiliana W');
  });

  testWidgets('both sides of a hard choice fit in the window', (tester) async {
    await start(
      tester,
      rich.copyWith(story: rich.story.copyWith(pendingEvent: 'hospital_call')),
      1.3,
    );
    await tester.tap(find.byKey(const Key('life-event')));
    await settle(tester);
    expect(find.byKey(const Key('event-right')), findsNothing);
    await tester.ensureVisible(find.byKey(const Key('event-choice-1')));
    await tester.tap(find.byKey(const Key('event-choice-1')));
    await settle(tester);
    expect(find.byKey(const Key('event-right')), findsOneWidget);
    expect(find.byKey(const Key('event-wrong')), findsOneWidget);
  });

  testWidgets('every event and every way it turns out fits', (tester) async {
    final name = 'W' * Child.maxNameLength;
    final full = rich.copyWith(
      balance: const Money.dollars(987654321),
      wealthMilestones: engine.config.wealthMilestones.length,
      story: rich.story.copyWith(
        flags: {partnerFlag, kidsFlag},
        ventures: {...rich.story.ventures, 'rental'},
        children: [
          for (var i = 0; i < 3; i++)
            Child(name: name, isGirl: i.isEven, born: 0),
        ],
        eventChild: 2,
      ),
    );
    for (final event in engine.config.events) {
      // The letter from the army opens by itself and can end the life.
      if (event.id == deployedEventId) continue;
      final waiting = full.copyWith(
        story: full.story.copyWith(pendingEvent: event.id),
      );
      for (final (i, choice) in event.choices.indexed) {
        for (final outcome in choice.outcomes) {
          // A life in which the answer turns out this way.
          final s = [
            for (var seed = 2; seed < 400; seed++)
              waiting.copyWith(rngSeed: seed),
          ].firstWhere((s) => engine.eventOutcome(s, choice) == outcome);
          await tester.pumpWidget(const SizedBox.shrink());
          await start(tester, s, 1.3);
          await tester.tap(find.byKey(const Key('life-event')));
          await settle(tester);
          final button = find.byKey(Key('event-choice-$i'));
          await tester.ensureVisible(button);
          await settle(tester);
          await tester.tap(button);
          await settle(tester);
          expect(
            find.text(s.story.children.last.tell(outcome.text)),
            findsOneWidget,
            reason: event.id,
          );
          final done = find.byKey(const Key('event-done'));
          await tester.ensureVisible(done);
          await settle(tester);
          await tester.tap(done);
          await settle(tester);
          expect(
            find.byKey(const Key('life-event-dialog')),
            findsNothing,
            reason: event.id,
          );
        }
      }
    }
  });

  testWidgets('a rise in spending waits for the event to be read', (
    tester,
  ) async {
    await start(
      tester,
      rich.copyWith(
        balance: const Money.dollars(987654321),
        story: rich.story.copyWith(pendingEvent: 'marathon'),
      ),
      1,
    );
    await tester.tap(find.byKey(const Key('life-event')));
    final game = ProviderScope.containerOf(
      tester.element(find.byType(PlayScreen)),
    );
    // Opening the window is not a tap of work.
    expect(game.read(gameControllerProvider).stats.taps, rich.stats.taps);
    await settle(tester);
    await tester.tap(find.byKey(const Key('event-choice-1')));
    await settle(tester);
    expect(find.byKey(const Key('lifestyle-creep')), findsNothing);
    await tester.tap(find.byKey(const Key('event-done')));
    await settle(tester);
    await settle(tester);
    expect(find.byKey(const Key('life-event-dialog')), findsNothing);
    expect(find.byKey(const Key('lifestyle-creep')), findsOneWidget);
  });

  testWidgets('closing a window twice at once does not close the game', (
    tester,
  ) async {
    await start(tester, rich, 1);
    final row = find.byType(PanelRow).hitTestable().first;
    await tester.tap(row);
    await settle(tester);
    final close = find.byKey(const Key('details-close'));
    expect(close, findsOneWidget);
    await tester.tap(close);
    await tester.tap(close);
    await settle(tester);
    expect(close, findsNothing);
    expect(find.byType(PlayScreen), findsOneWidget);
  });

  testWidgets('achievements of a finished life do not show in the next one', (
    tester,
  ) async {
    await start(tester, engine.newGame(), 1);
    final game = ProviderScope.containerOf(
      tester.element(find.byType(PlayScreen)),
    ).read(gameControllerProvider.notifier);
    for (var i = 0; i < 1000; i++) {
      game.click();
    }
    await settle(tester);
    final window = find.byKey(const Key('achievement-window'));
    expect(window, findsOneWidget);
    unawaited(game.startNewLife());
    await settle(tester);
    expect(window, findsNothing);
  });

  testWidgets('a business shows the rank it waits for', (tester) async {
    expect(engine.roleIndex(rich), lessThan(5));
    final others = {
      for (final v in engine.config.ventures)
        if (v.id != 'building') v.id,
    };
    // The apartment it grows from is owned, but the rank is still too low.
    await start(
      tester,
      rich.copyWith(story: rich.story.copyWith(ventures: others)),
      1,
    );
    await tester.tap(find.byKey(const Key('tab-money')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('section-1')));
    await settle(tester);
    final row = find.byKey(const Key('venture-building'));
    await tester.dragUntilVisible(
      row,
      find.byType(PanelRow).hitTestable().first,
      const Offset(0, -60),
    );
    expect(
      find.descendant(of: row, matching: find.text('General Partner')),
      findsOneWidget,
    );
  });
}
