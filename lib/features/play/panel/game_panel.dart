import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/game_controller.dart';
import '../../../application/platform.dart';
import 'achievements_tab.dart';
import 'career_tab.dart';
import 'life_tab.dart';
import 'locked_tab.dart';
import 'one_time_tab.dart';
import 'panel_row.dart';
import 'passive_tab.dart';
import 'profile_tab.dart';
import 'skills_tab.dart';
import 'store_tab.dart';

/// The eight sections at the bottom of the screen.
enum PanelTab {
  career('Grow your career', 'Career', Icons.work_rounded),
  life('Your life', 'Life', Icons.home_rounded),
  skills('Learn skills', 'Skills', Icons.psychology_rounded),
  passive('Passive income', 'Passive', Icons.savings_rounded),
  oneTime('Projects, team and tools', 'Work', Icons.assignment_rounded),
  achievements('Achievements', 'Awards', Icons.emoji_events_rounded),
  store('Store', 'Store', Icons.storefront_rounded),
  profile('Profile', 'Profile', Icons.person_rounded);

  const PanelTab(this.title, this.label, this.icon);

  final String title;
  final String label;
  final IconData icon;

  /// Whether this tab stays locked until a certain career level.
  bool get opensLater => this == skills || this == passive;

  Widget build() => switch (this) {
    career => const CareerTab(),
    life => const LifeTab(),
    skills => const SkillsTab(),
    oneTime => const OneTimeTab(),
    passive => const PassiveTab(),
    achievements => const AchievementsTab(),
    store => const StoreTab(),
    profile => const ProfileTab(),
  };
}

/// The panel at the bottom: a header, the chosen tab's content (about three
/// rows) and the tab bar. The header's arrow, or a swipe on the header,
/// expands it over the main area and back.
class GamePanel extends StatefulWidget {
  const GamePanel({
    required this.collapsedHeight,
    required this.expandedHeight,
    super.key,
  });

  final double collapsedHeight;
  final double expandedHeight;

  static const double headerHeight = 40;
  static const double tabBarHeight = 60;

  /// The height that shows [rows] rows of a tab, header and tab bar
  /// included.
  static double heightFor(double rows) =>
      headerHeight + tabBarHeight + PanelRow.height * rows + 14;

  @override
  State<GamePanel> createState() => _GamePanelState();
}

class _GamePanelState extends State<GamePanel> {
  PanelTab _tab = PanelTab.career;
  bool _expanded = false;

  void _select(PanelTab tab) => setState(() => _tab = tab);

  void _setExpanded(bool value) {
    if (value != _expanded) setState(() => _expanded = value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      height: _expanded ? widget.expandedHeight : widget.collapsedHeight,
      child: Material(
        key: const Key('game-panel'),
        color: colors.surfaceContainerLowest,
        elevation: 8,
        shadowColor: Colors.black26,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragEnd: (d) {
                final v = d.primaryVelocity ?? 0;
                if (v < -200) _setExpanded(true);
                if (v > 200) _setExpanded(false);
              },
              child: SizedBox(
                height: GamePanel.headerHeight,
                child: Padding(
                  padding: const EdgeInsets.only(left: 16, right: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _tab.title,
                          key: const Key('panel-title'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      IconButton(
                        key: const Key('panel-expand'),
                        tooltip: _expanded ? 'Show less' : 'Show more',
                        onPressed: () => _setExpanded(!_expanded),
                        icon: Icon(
                          _expanded
                              ? Icons.keyboard_arrow_down_rounded
                              : Icons.keyboard_arrow_up_rounded,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: KeyedSubtree(
                key: ValueKey(_tab),
                child: _tab.opensLater
                    ? LockedUntilLevel(tab: _tab)
                    : _tab.build(),
              ),
            ),
            _TabBar(selected: _tab, onSelect: _select),
          ],
        ),
      ),
    );
  }
}

class _TabBar extends ConsumerWidget {
  const _TabBar({required this.selected, required this.onSelect});

  final PanelTab selected;
  final ValueChanged<PanelTab> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeProvider);
    final engine = ref.watch(gameEngineProvider);
    final open = ref.watch(gameControllerProvider.select(engine.moneyTabsOpen));
    final colors = Theme.of(context).colorScheme;
    return Container(
      height: GamePanel.tabBarHeight,
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        children: [
          for (final tab in PanelTab.values)
            if (tab != PanelTab.store || store)
              Expanded(
                child: _TabButton(
                  tab: tab,
                  selected: tab == selected,
                  locked: tab.opensLater && !open,
                  onTap: () => onSelect(tab),
                ),
              ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.tab,
    required this.selected,
    required this.locked,
    required this.onTap,
  });

  final PanelTab tab;
  final bool selected;

  /// Shows a lock instead of the icon. The tab still opens, to say what
  /// unlocks it.
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = selected
        ? colors.onPrimaryContainer
        : locked
        ? colors.outline
        : colors.onSurfaceVariant;
    return Semantics(
      selected: selected,
      button: true,
      label: locked ? '${tab.title}, locked' : tab.title,
      child: InkWell(
        key: Key('tab-${tab.name}'),
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: selected ? colors.primaryContainer : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                locked ? Icons.lock_rounded : tab.icon,
                color: color,
                size: 24,
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  tab.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
