import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/game_controller.dart';
import '../../../application/game_sounds.dart';
import '../../../domain/skill.dart';
import 'details_dialog.dart';
import 'panel_row.dart';

/// Skills learned level by level for money. Investing skills open and
/// improve investments; life skills help in everyday life.
class SkillsTab extends ConsumerWidget {
  const SkillsTab({super.key});

  static const Map<String, (IconData, Color)> _looks = {
    'stocks': (Icons.show_chart_rounded, Color(0xFF22C55E)),
    'bonds': (Icons.receipt_long_rounded, Color(0xFF64748B)),
    'etf': (Icons.pie_chart_rounded, Color(0xFF3B82F6)),
    'options': (Icons.casino_rounded, Color(0xFFA855F7)),
    'crypto': (Icons.currency_bitcoin_rounded, Color(0xFFF59E0B)),
    'focus': (Icons.center_focus_strong_rounded, Color(0xFFEF4444)),
    'frugality': (Icons.savings_rounded, Color(0xFF14B8A6)),
    'negotiation': (Icons.handshake_rounded, Color(0xFFF97316)),
    'relationships': (Icons.favorite_rounded, Color(0xFFEC4899)),
    'parenting': (Icons.child_care_rounded, Color(0xFF8B5CF6)),
    'tax': (Icons.account_balance_wallet_rounded, Color(0xFF0EA5E9)),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(
      fontWeight: FontWeight.w900,
      color: Theme.of(context).colorScheme.outline,
    );
    Widget header(String text) => Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 2),
      child: Text(text, style: style),
    );
    final skills = engine.config.skills;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      children: [
        header('INVESTING'),
        for (final skill in skills)
          if (skill.group == SkillGroup.investing) _row(skill),
        header('LIFE'),
        for (final skill in skills)
          if (skill.group == SkillGroup.life) _row(skill),
      ],
    );
  }

  Widget _row(SkillSpec skill) => _SkillRow(
    skill: skill,
    look: _looks[skill.id] ?? (Icons.lightbulb_rounded, Colors.amber),
  );
}

class _SkillRow extends ConsumerWidget {
  const _SkillRow({required this.skill, required this.look});

  final SkillSpec skill;
  final (IconData, Color) look;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final (level, affordable, price) = ref.watch(
      gameControllerProvider.select(
        (s) => (
          s.skillLevel(skill.id),
          engine.canLearnSkill(s, skill.id),
          engine.nextSkillCost(s, skill.id),
        ),
      ),
    );
    final (icon, color) = look;
    final maxed = level >= skill.maxLevel;

    final Widget trailing;
    if (maxed) {
      trailing = const DoneBadge('Max');
    } else {
      trailing = PriceButton.price(
        key: Key('learn-${skill.id}'),
        price: price,
        onPressed: affordable
            ? () {
                ref.read(gameControllerProvider.notifier).learnSkill(skill.id);
                ref.read(gameSoundsProvider).purchase();
              }
            : null,
      );
    }

    return PanelRow(
      subtitleLines: 3,
      key: Key('skill-${skill.id}'),
      icon: icon,
      color: color,
      title: '${skill.name} · $level/${skill.maxLevel}',
      subtitle: skill.effect,
      trailing: trailing,
      onTap: () => showDetails(context, (context, ref) {
        final s = ref.watch(gameControllerProvider);
        final now = s.skillLevel(skill.id);
        final opens = [
          for (final i in engine.config.investments)
            if (i.skillId == skill.id)
              '${i.name} at level ${i.requiredSkillLevel}',
        ];
        return DetailsCard(
          icon: icon,
          color: color,
          title: skill.name,
          description: skill.effect,
          facts: [
            ('Level', '$now/${skill.maxLevel}'),
            if (now < skill.maxLevel)
              ('Next level costs', engine.nextSkillCost(s, skill.id).format()),
            if (opens.isNotEmpty) ('Opens', opens.join(', ')),
          ],
          action: now < skill.maxLevel ? _LearnButton(skill: skill) : null,
        );
      }),
    );
  }
}

/// The Learn button of a skill's details window.
class _LearnButton extends ConsumerWidget {
  const _LearnButton({required this.skill});

  final SkillSpec skill;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final (price, affordable) = ref.watch(
      gameControllerProvider.select(
        (s) => (
          engine.nextSkillCost(s, skill.id),
          engine.canLearnSkill(s, skill.id),
        ),
      ),
    );
    return PriceButton.price(
      key: const Key('details-buy'),
      price: price,
      onPressed: affordable
          ? () {
              ref.read(gameControllerProvider.notifier).learnSkill(skill.id);
              ref.read(gameSoundsProvider).purchase();
            }
          : null,
    );
  }
}
