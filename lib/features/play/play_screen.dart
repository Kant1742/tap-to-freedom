import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/ads.dart';
import '../../application/game_controller.dart';
import '../../application/store.dart';
import 'away_message.dart';
import 'game_over.dart';
import 'idle_pause.dart';
import 'money_notices.dart';
import 'achievement_celebration.dart';
import 'panel/game_panel.dart';
import 'panel/panel_row.dart';
import 'scenario_goal.dart';
import 'tap_sound_window.dart';
import 'tips.dart';
import 'welcome.dart';
import 'widgets/money_summary.dart';
import 'widgets/tap_field.dart';
import 'widgets/work_area.dart';

/// The main game screen: the money overview and the person on top, always
/// the same, and the panel of tabs at the bottom.
class PlayScreen extends ConsumerWidget {
  const PlayScreen({super.key});

  /// Room the money summary and the person need at least.
  static const double _mainAreaMinHeight = 330;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showWelcome = ref.watch(welcomeProvider);
    // Keeps the store listening from the start, so a purchase finished
    // while the app was closed is delivered right away.
    ref.listen(storeControllerProvider, (_, _) {});
    // Starts the ad network early: it asks for consent where needed.
    ref.listen(adControllerProvider, (_, _) {});

    final screen = Scaffold(
      body: SafeArea(
        bottom: false,
        minimum: const EdgeInsets.only(top: 4),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final height = constraints.maxHeight;
            final bottomInset = MediaQuery.paddingOf(context).bottom;
            // Three rows of the panel when there is room; fewer on small
            // screens so the main area always fits.
            final rows =
                ((height -
                            _mainAreaMinHeight -
                            bottomInset -
                            GamePanel.heightFor(0)) /
                        PanelRow.height)
                    .clamp(1.0, 3.0);
            final panel = GamePanel.heightFor(rows) + bottomInset;
            return Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  bottom: panel - 16,
                  child: const TapField(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(16, 8, 16, 20),
                      child: Column(
                        children: [
                          MoneySummary(),
                          Expanded(child: WorkArea()),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: GamePanel(
                    collapsedHeight: panel,
                    expandedHeight: height,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );

    return Stack(
      children: [
        screen,
        const Positioned.fill(child: WorkFloaters()),
        const Positioned.fill(child: AchievementCelebration()),
        const Positioned.fill(child: ScenarioGoalWindow()),
        const AwayMessage(),
        const MoneyNotices(),
        const IdlePause(),
        if (ref.watch(gameControllerProvider.select((s) => s.isOver)))
          const Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: GameOverOverlay(),
            ),
          ),
        if (showWelcome)
          const Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: WelcomeOverlay(),
            ),
          ),
        if (ref.watch(tipsProvider))
          const Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: TipsOverlay(),
            ),
          ),
        if (ref.watch(tapSoundMissingProvider))
          const Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: TapSoundWindow(),
            ),
          ),
      ],
    );
  }
}
