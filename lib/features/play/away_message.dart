import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/close_window.dart';
import '../../app/theme.dart';
import '../../application/game_controller.dart';
import 'news_window.dart';

/// Shows "While you were away" when the bank earned interest while the
/// app was closed. Invisible otherwise.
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
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (context) => _AwayDialog(report: report),
    );
    _showing = false;
    if (mounted) _report.value = null;
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _AwayDialog extends StatelessWidget {
  const _AwayDialog({required this.report});

  final AwayReport report;

  static String _duration(int seconds) {
    final h = seconds ~/ 3600;
    final m = seconds % 3600 ~/ 60;
    if (h == 0) return '$m min';
    return m == 0 ? '$h h' : '$h h $m min';
  }

  @override
  Widget build(BuildContext context) {
    return NewsWindow(
      key: const Key('away-message'),
      tone: NewsTone.money,
      mood: NewsMood.happy,
      speech: 'My money worked while I rested!',
      title: 'While you were away',
      facts: [
        (
          icon: Icons.account_balance_rounded,
          color: const Color(0xFF3B82F6),
          label: 'Bank interest',
          value: '+${report.interest.format()}',
          valueColor: AppTheme.gain,
        ),
        (
          icon: Icons.schedule_rounded,
          color: const Color(0xFF64748B),
          label: 'Time away',
          value: _duration(report.realSeconds),
          valueColor: null,
        ),
      ],
      note:
          'Time, age and everything else waited for you.'
          '${report.capped ? ' The bank pays for up to 3 hours away.' : ''}',
      button: FilledButton(
        onPressed: () => closeWindow(context),
        child: const Text('Nice!'),
      ),
    );
  }
}
