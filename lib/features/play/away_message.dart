import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/close_window.dart';
import '../../app/theme.dart';
import '../../application/game_controller.dart';
import '../../domain/money.dart';
import '../../domain/scenario_rules.dart';
import 'news_window.dart';
import 'panel/panel_row.dart';
import '../../l10n/tr.dart';

/// Welcomes the player back after a long break, and shows "While you were
/// away" when the bank earned interest during a short one. Invisible
/// otherwise.
class AwayMessage extends ConsumerStatefulWidget {
  const AwayMessage({super.key});

  @override
  ConsumerState<AwayMessage> createState() => _AwayMessageState();
}

class _AwayMessageState extends ConsumerState<AwayMessage> {
  late final ValueNotifier<AwayReport?> _report;
  bool _showing = false;

  @override
  void initState() {
    super.initState();
    _report = ref.read(gameControllerProvider.notifier).awayReport;
    _report.addListener(_changed);
    WidgetsBinding.instance.addPostFrameCallback((_) => _changed());
  }

  @override
  void dispose() {
    _report.removeListener(_changed);
    super.dispose();
  }

  Future<void> _changed() async {
    final report = _report.value;
    if (report == null || _showing || !mounted) return;
    _showing = true;
    // Time waits until the player has read it.
    await ref
        .read(gameControllerProvider.notifier)
        .whilePaused(
          () => showDialog<void>(
            context: context,
            barrierDismissible: true,
            builder: (context) => report.visit == null
                ? _AwayDialog(report: report)
                : WelcomeBackWindow(report: report),
          ),
        );
    _showing = false;
    if (mounted) _report.value = null;
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Without the cents from $1,000 up, so it fits beside its label.
String _short(Money money) {
  final text = money.format();
  return money < const Money.dollars(1000)
      ? text.replaceFirst('.00', '')
      : text.split('.').first;
}

class _AwayDialog extends StatelessWidget {
  const _AwayDialog({required this.report});

  final AwayReport report;

  static String _duration(int seconds) {
    final h = seconds ~/ 3600;
    final m = seconds % 3600 ~/ 60;
    if (h == 0) return tr('{minutes} min', {'minutes': m});
    return m == 0
        ? tr('{hours} h', {'hours': h})
        : tr('{hours} h {minutes} min', {'hours': h, 'minutes': m});
  }

  @override
  Widget build(BuildContext context) {
    return NewsWindow(
      key: const Key('away-message'),
      tone: NewsTone.money,
      mood: NewsMood.happy,
      speech: tr('My money worked while I rested!'),
      title: tr('While you were away'),
      facts: [
        (
          icon: Icons.account_balance_rounded,
          color: const Color(0xFF3B82F6),
          label: tr('Bank interest'),
          value: '+${_short(report.interest)}',
          valueColor: AppTheme.gain,
        ),
        (
          icon: Icons.schedule_rounded,
          color: const Color(0xFF64748B),
          label: tr('Time away'),
          value: _duration(report.realSeconds),
          valueColor: null,
        ),
      ],
      note: [
        tr('Time, age and everything else waited for you.'),
        if (report.capped) tr('The bank pays for up to 3 hours away.'),
      ].join(' '),
      button: FilledButton(
        onPressed: () => closeWindow(context),
        child: Text(tr('Nice!')),
      ),
    );
  }
}

/// Where the player left off, after a long break: what the last visit
/// earned, the next promotion and the goal of this life.
class WelcomeBackWindow extends ConsumerWidget {
  const WelcomeBackWindow({required this.report, super.key});

  final AwayReport report;

  /// The character says these in turn.
  static const _lines = [
    'There you are! Where were we?',
    "I'm back! I hope my boss didn't notice.",
    "You're back. I was getting bored.",
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final state = ref.watch(gameControllerProvider);
    final career = engine.career(state);
    final scenario = engine.scenarioOf(state);
    final interest = report.interest > Money.zero;
    final earned = report.lastVisitEarned;
    // The jokes do not fit a war or a lost job.
    final lines = [
      ...scenario.isHard ? _lines.take(1) : _lines,
      if (interest) tr('My money worked while I rested!'),
    ];
    final next = career.nextRole;
    final upgrades = career.upgradesToNextRole ?? 0;
    final goals = [
      if (next != null)
        _Progress(
          icon: Icons.trending_up_rounded,
          color: const Color(0xFF2563EB),
          label: tr('Next step'),
          title: tr('Become {next}', {'next': tr(next.name)}),
          note: tr('{upgrades} {upgrades|upgrade|upgrades} to go', {
            'upgrades': upgrades,
          }),
          share: (career.level - 1) / career.role.levels!,
        ),
      if (scenario.hasGoal)
        _Progress(
          icon: Icons.flag_rounded,
          color: AppTheme.gain,
          label: tr('Goal of this life'),
          // The age stays on one line with its word.
          title: scenario.goalText.replaceFirst(
            'before age ',
            'before age\u00A0',
          ),
          note: engine.goalProgress(state),
          share: engine.goalShare(state),
        ),
    ];
    return NewsWindow(
      key: const Key('welcome-back'),
      tone: NewsTone.money,
      mood: NewsMood.happy,
      speech: tr(lines[report.visit! % lines.length]),
      title: tr('Welcome back'),
      facts: [
        if (earned != null && earned > Money.zero)
          (
            icon: Icons.history_rounded,
            color: const Color(0xFFF97316),
            label: tr('Last visit'),
            value: tr('Earned {money}', {'money': _short(earned)}),
            valueColor: null,
          ),
        if (interest)
          (
            icon: Icons.account_balance_rounded,
            color: const Color(0xFF3B82F6),
            label: tr('Bank interest'),
            value: '+${_short(report.interest)}',
            valueColor: AppTheme.gain,
          ),
      ],
      button: FilledButton(
        onPressed: () => closeWindow(context),
        child: Text(tr('Let\'s go')),
      ),
      children: [
        if (goals.isNotEmpty) ...[
          const SizedBox(height: 10),
          Material(
            color: panelCardColor(context),
            borderRadius: BorderRadius.circular(16),
            child: Column(children: goals),
          ),
        ],
        const SizedBox(height: 10),
        Text(
          [
            tr('Time and age waited for you.'),
            if (interest && report.capped)
              tr('The bank pays for up to 3 hours away.'),
          ].join(' '),
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

/// A goal and how far along it is.
class _Progress extends StatelessWidget {
  const _Progress({
    required this.icon,
    required this.color,
    required this.label,
    required this.title,
    required this.note,
    required this.share,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String title;
  final String note;
  final double share;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 19, color: color),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.25,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: share,
                  minHeight: 8,
                  color: color,
                  backgroundColor: color.withValues(alpha: 0.15),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                note,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
