import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/close_window.dart';
import '../../app/theme.dart';
import '../../application/game_controller.dart';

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
    return AlertDialog(
      key: const Key('away-message'),
      icon: const Icon(
        Icons.account_balance_rounded,
        size: 40,
        color: Color(0xFF3B82F6),
      ),
      title: const Text('While you were away'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '+${report.interest.format()}',
            key: const Key('away-interest'),
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: AppTheme.gain,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your bank deposit earned interest for '
            '${_duration(report.realSeconds)}. Time, age and everything else '
            'wait for you.'
            '${report.capped ? ' The bank pays for up to 3 hours away.' : ''}',
            textAlign: TextAlign.center,
          ),
        ],
      ),
      actions: [
        FilledButton(
          onPressed: () => closeWindow(context),
          child: const Text('Nice!'),
        ),
      ],
    );
  }
}
