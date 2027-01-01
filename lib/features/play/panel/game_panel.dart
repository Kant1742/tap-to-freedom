import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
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

/// The tabs at the bottom of the screen.
enum PanelTab {
  work('Work', 'Work', Icons.work_rounded, ['Career', 'Jobs', 'Team & tools']),
  money('Money', 'Money', Icons.savings_rounded, ['Investments', 'Businesses']),
  life('Your life', 'Life', Icons.home_rounded, [
    'Energy & health',
    'Lifestyle',
    'Dreams',
  ]),
  skills('Learn skills', 'Skills', Icons.psychology_rounded),
  store('Perks', 'Perks', Icons.card_giftcard_rounded),
  profile('Profile', 'Profile', Icons.person_rounded, ['Stats', 'Awards']);

  const PanelTab(this.title, this.label, this.icon, [this.sections = const []]);

  /// The switch at the top of the tab; empty when the tab is one list.
  final List<String> sections;

  final String title;
  final String label;
  final IconData icon;

  /// Whether this tab stays locked until a certain career level.
  bool get opensLater => this == skills || this == money;

  Widget build([int section = 0]) => switch (this) {
    work => switch (section) {
      0 => const CareerTab(),
      1 => const JobsTab(),
      _ => const TeamToolsTab(),
    },
    life => LifeTab(section: section),
    skills => const SkillsTab(),
    money => PassiveTab(section: section),
    store => const StoreTab(),
    profile => section == 0 ? const ProfileTab() : const AchievementsTab(),
  };
}

/// The red dot that says something waits in a tab or section.
class NewsDot extends StatelessWidget {
  const NewsDot({super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: 9,
    height: 9,
    decoration: const BoxDecoration(
      color: Color(0xFFEF4444),
      shape: BoxShape.circle,
    ),
  );
}

/// The section of [tab] where something waits: a gig that is ready, or a
/// new award.
int? newsSection(WidgetRef ref, PanelTab tab) {
  final engine = ref.watch(gameEngineProvider);
  final gig = ref.watch(gameControllerProvider.select(engine.canDoGig));
  final award = ref.watch(
    gameControllerProvider.select(
      (s) => s.achievements.length > s.story.awardsSeen,
    ),
  );
  return switch (tab) {
    PanelTab.work when gig => 1,
    PanelTab.profile when award => 1,
    _ => null,
  };
}

/// The sections of a tab as folder tabs, in place of its title. The open
/// one is one piece with the list below it.
class _SectionSwitch extends ConsumerWidget {
  const _SectionSwitch({
    required this.tab,
    required this.selected,
    required this.onSelect,
  });

  final PanelTab tab;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final news = newsSection(ref, tab);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (i, name) in tab.sections.indexed)
          Expanded(
            flex: name.length + 7,
            child: Semantics(
              button: true,
              selected: i == selected,
              child: GestureDetector(
                key: Key('section-$i'),
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(i),
                child: SizedBox(
                  height: GamePanel.headerHeight,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      height: i == selected ? 44 : 38,
                      margin: const EdgeInsets.only(right: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: i == selected
                            ? panelColor(context)
                            : panelColor(context).withValues(alpha: 0.35),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(14),
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          children: [
                            Text(
                              name,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: i == selected
                                    ? FontWeight.w900
                                    : FontWeight.w700,
                                color: i == selected
                                    ? colors.onSurface
                                    : colors.onSurfaceVariant,
                              ),
                            ),
                            if (news == i && i != selected) ...const [
                              SizedBox(width: 5),
                              NewsDot(),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The color behind the cards of the panel.
Color panelColor(BuildContext context) {
  final theme = Theme.of(context);
  return theme.brightness == Brightness.light
      ? const Color(0xFFF1F5F0)
      : theme.colorScheme.surfaceContainerLow;
}

/// The strip behind the folder tabs.
Color _stripColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.light
    ? const Color(0xFFB9DCC0)
    : const Color(0xFF2F5A3C);

/// The panel at the bottom: a header, the chosen tab's content (about three
/// rows) and the tab bar. The header's arrow, or a swipe on the header,
/// expands it over the main area and back.
class GamePanel extends ConsumerStatefulWidget {
  const GamePanel({
    required this.collapsedHeight,
    required this.expandedHeight,
    super.key,
  });

  final double collapsedHeight;
  final double expandedHeight;

  static const double headerHeight = 50;
  static const double tabBarHeight = 60;

  /// The height that shows [rows] rows of a tab, header and tab bar
  /// included.
  static double heightFor(double rows) =>
      headerHeight + tabBarHeight + PanelRow.height * rows + 24;

  @override
  ConsumerState<GamePanel> createState() => _GamePanelState();
}

class _GamePanelState extends ConsumerState<GamePanel> {
  PanelTab _tab = PanelTab.work;
  final Map<PanelTab, int> _sections = {};
  bool _expanded = false;

  /// Opens [tab] where it was left. A tap on the tab that is already open
  /// moves to its next section, and from the last one back to the first.
  void _select(PanelTab tab) {
    final engine = ref.read(gameEngineProvider);
    final locked =
        tab.opensLater &&
        !engine.moneyTabsOpen(ref.read(gameControllerProvider));
    setState(() {
      if (tab == _tab && tab.sections.isNotEmpty && !locked) {
        _sections[tab] = ((_sections[tab] ?? 0) + 1) % tab.sections.length;
      }
      _tab = tab;
    });
  }

  void _setExpanded(bool value) {
    if (value != _expanded) setState(() => _expanded = value);
  }

  @override
  Widget build(BuildContext context) {
    final open = ref.watch(
      gameControllerProvider.select(
        ref.watch(gameEngineProvider).moneyTabsOpen,
      ),
    );
    // A new life opens on the career and the character, not wherever the
    // last life was left.
    ref.listen(gameControllerProvider.select((s) => s.elapsedMinutes), (
      before,
      now,
    ) {
      if (before == null || now >= before) return;
      setState(() {
        _tab = PanelTab.work;
        _sections.clear();
        _expanded = false;
      });
    });
    final section = _sections[_tab] ?? 0;
    final sections = _tab.sections.isNotEmpty && (open || !_tab.opensLater);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      height: _expanded ? widget.expandedHeight : widget.collapsedHeight,
      child: Material(
        key: const Key('game-panel'),
        color: panelColor(context),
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
              child: Container(
                height: GamePanel.headerHeight,
                // Every tab has the strip, so nothing jumps between them.
                color: _stripColor(context),
                child: Padding(
                  padding: const EdgeInsets.only(left: 12, right: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: sections
                            ? _SectionSwitch(
                                tab: _tab,
                                selected: section,
                                onSelect: (i) =>
                                    setState(() => _sections[_tab] = i),
                              )
                            : Text(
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
                      if (_tab == PanelTab.profile) const SettingsButton(),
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
            const SizedBox(height: 10),
            Expanded(
              child: KeyedSubtree(
                key: const Key('panel-content'),
                child: KeyedSubtree(
                  key: ValueKey((_tab, section)),
                  // Every button in a row is the same size, so they line up.
                  child: FilledButtonTheme(
                    data: FilledButtonThemeData(
                      style: FilledButton.styleFrom(
                        minimumSize: rowButtonSize,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: const StadiumBorder(),
                        textStyle: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    child: _tab.opensLater
                        ? LockedUntilLevel(tab: _tab, section: section)
                        : _tab.build(section),
                  ),
                ),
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
        color: panelCardColor(context),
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
                  news: tab != selected && newsSection(ref, tab) != null,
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
    required this.news,
    required this.onTap,
  });

  final PanelTab tab;
  final bool selected;
  final bool news;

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
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    locked ? Icons.lock_rounded : tab.icon,
                    color: color,
                    size: 24,
                  ),
                  if (news)
                    const Positioned(right: -7, top: -1, child: NewsDot()),
                ],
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
