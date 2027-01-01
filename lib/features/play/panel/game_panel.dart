import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../application/game_controller.dart';
import '../../../application/platform.dart';
import '../achievement_celebration.dart';
import 'achievements_tab.dart';
import 'career_tab.dart';
import 'life_tab.dart';
import 'locked_tab.dart';
import 'news.dart';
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
  profile('Profile', 'Profile', Icons.person_rounded, [
    'Stats',
    'Achievements',
  ]);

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

/// What waits in [tab], if anything.
News? newsIn(WidgetRef ref, PanelTab tab) {
  final waiting = ref.watch(waitingProvider);
  return News.values
      .where((news) => _placeOf(news).$1 == tab && _isWaiting(waiting, news))
      .firstOrNull;
}

/// The tab and section where [news] waits.
(PanelTab, int) _placeOf(News news) => switch (news) {
  News.gig => (PanelTab.work, 1),
  News.achievement => (PanelTab.profile, 1),
};

bool _isWaiting(Waiting waiting, News news) => switch (news) {
  News.gig => waiting.gig,
  News.achievement => waiting.achievements > 0,
};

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
    final news = newsIn(ref, tab);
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
                            if (news != null &&
                                _placeOf(news).$2 == i &&
                                i != selected) ...[
                              const SizedBox(width: 5),
                              NewsMark(news),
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

  /// How long a bubble stays before only the mark on the tab is left.
  static const Duration _bubbleTime = Duration(seconds: 5);

  /// The bubbles on screen, each with the time it has left.
  final Map<News, Timer> _bubbles = {};

  /// New achievements whose window is still open: their bubble comes after.
  bool _achievementLater = false;

  @override
  void dispose() {
    for (final timer in _bubbles.values) {
      timer.cancel();
    }
    super.dispose();
  }

  void _showBubble(News news) {
    _bubbles[news]?.cancel();
    setState(
      () => _bubbles[news] = Timer(_bubbleTime, () => _hideBubble(news)),
    );
  }

  void _hideBubble(News news) {
    final timer = _bubbles[news];
    if (timer == null) return;
    timer.cancel();
    setState(() => _bubbles.remove(news));
  }

  /// Something new waits, or nothing does any more.
  void _waitingChanged(Waiting? before, Waiting now) {
    if (now.gig && before?.gig == false) _showBubble(News.gig);
    if (!now.gig) _hideBubble(News.gig);
    if (now.achievements > (before?.achievements ?? 0)) {
      _achievementLater = ref.read(celebratingProvider);
      if (!_achievementLater) _showBubble(News.achievement);
    }
    if (now.achievements == 0) {
      _achievementLater = false;
      _hideBubble(News.achievement);
    }
  }

  void _celebratingChanged(bool celebrating) {
    if (celebrating) {
      _achievementLater |= _bubbles.containsKey(News.achievement);
      _hideBubble(News.achievement);
    } else if (_achievementLater) {
      _achievementLater = false;
      _showBubble(News.achievement);
    }
  }

  /// Takes the player straight to [news], which lights up there.
  void _goTo(News news) {
    final (tab, section) = _placeOf(news);
    ref.read(spotlightProvider.notifier).on(news);
    _hideBubble(news);
    setState(() {
      _tab = tab;
      _sections[tab] = section;
    });
  }

  void _openSection(int section) {
    ref.read(spotlightProvider.notifier).off();
    setState(() => _sections[_tab] = section);
  }

  /// Opens [tab] where it was left. A tap on the tab that is already open
  /// moves to its next section, and from the last one back to the first.
  void _select(PanelTab tab) {
    final engine = ref.read(gameEngineProvider);
    final locked =
        tab.opensLater &&
        !engine.moneyTabsOpen(ref.read(gameControllerProvider));
    ref.read(spotlightProvider.notifier).off();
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
      _achievementLater = false;
      News.values.forEach(_hideBubble);
    });
    ref.listen(waitingProvider, _waitingChanged);
    ref.listen(celebratingProvider, (_, now) => _celebratingChanged(now));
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
        child: Stack(
          children: [
            Column(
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
                                    onSelect: _openSection,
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
            for (final news in News.values)
              _Bubble(
                news: news,
                shown:
                    _bubbles.containsKey(news) &&
                    _placeOf(news) != (_tab, section),
                onTap: () => _goTo(news),
              ),
          ],
        ),
      ),
    );
  }
}

/// The bubble of [news] over its tab, growing out of it and back.
class _Bubble extends ConsumerWidget {
  const _Bubble({required this.news, required this.shown, required this.onTap});

  final News news;
  final bool shown;
  final VoidCallback onTap;

  /// Space between the bubble and the side of the screen.
  static const double _side = 6;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = _placeOf(news).$1;
    final tabs = [
      for (final t in PanelTab.values)
        if (t != PanelTab.store || ref.watch(storeProvider)) t,
    ];
    final right = tabs.indexOf(tab) * 2 >= tabs.length;
    final fromSide = right
        ? tabs.length - 1 - tabs.indexOf(tab)
        : tabs.indexOf(tab);
    final count = ref.watch(waitingProvider).achievements;
    final text = !shown
        ? ''
        : switch (news) {
            News.gig => ref.watch(
              gameControllerProvider.select((s) {
                final engine = ref.read(gameEngineProvider);
                final pay = engine.gigPay(s);
                return 'Gig: +${pay.formatCompact()} · '
                    '${engine.tapsWorth(s, pay)}x';
              }),
            ),
            News.achievement =>
              count == 1 ? 'New achievement' : '$count new achievements',
          };
    return Positioned(
      left: _side,
      right: _side,
      bottom: GamePanel.tabBarHeight - 5,
      child: LayoutBuilder(
        builder: (context, box) {
          // The tab bar is padded by 4 on each side.
          final width = (box.maxWidth + 2 * _side - 8) / tabs.length;
          final corner = right ? Alignment.bottomRight : Alignment.bottomLeft;
          return Align(
            alignment: corner,
            heightFactor: 1,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 420),
              reverseDuration: const Duration(milliseconds: 180),
              switchInCurve: Curves.easeOutBack,
              switchOutCurve: Curves.easeIn,
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: animation,
                alignment: corner,
                child: child,
              ),
              child: shown
                  ? NewsBubble(
                      key: Key('bubble-${news.name}'),
                      news: news,
                      text: text,
                      fromRight: right,
                      tipInset: 4 + width * (fromSide + 0.5) - _side,
                      onTap: onTap,
                    )
                  : const SizedBox.shrink(),
            ),
          );
        },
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
                  news: tab == selected ? null : newsIn(ref, tab),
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
  final News? news;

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
                  if (news case final news?)
                    Positioned(
                      right: -13,
                      top: -5,
                      child: NewsMark(news, ring: true),
                    ),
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
