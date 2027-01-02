import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../domain/money.dart';
import '../widgets/tap_field.dart';

/// [text] with its first letter as a capital.
String capitalized(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

/// A short fact in a row, such as a lightning bolt with "+20".
typedef RowEffect = ({IconData? icon, Color? color, String text});

/// Rows that belong together on one card, under their [title].
class PanelCard extends StatelessWidget {
  const PanelCard({
    required this.children,
    this.title,
    this.note,
    this.titleIcon,
    this.progress,
    super.key,
  });

  final String? title;
  final IconData? titleIcon;

  /// A short grey text across from the title, such as a count.
  final String? note;

  /// A bar under the title, from 0 to 1.
  final double? progress;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
              child: Row(
                children: [
                  if (titleIcon != null) ...[
                    Icon(titleIcon, size: 16, color: colors.outline),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: Text(
                      title!,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: titleIcon == null ? null : colors.outline,
                      ),
                    ),
                  ),
                  if (note != null)
                    Text(
                      note!,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: colors.outline,
                      ),
                    ),
                ],
              ),
            ),
          if (progress != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  color: AppTheme.gain,
                ),
              ),
            ),
          if (children.isNotEmpty)
            Material(
              color: panelCardColor(context),
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, child) in children.indexed) ...[
                    if (i > 0)
                      Divider(
                        height: 1,
                        thickness: 1,
                        indent: 64,
                        color: colors.outlineVariant.withValues(alpha: 0.45),
                      ),
                    child,
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Cards stand out from the panel behind them, in light and dark.
Color panelCardColor(BuildContext context) {
  final theme = Theme.of(context);
  return theme.brightness == Brightness.light
      ? theme.colorScheme.surfaceContainerLowest
      : theme.colorScheme.surfaceContainerHigh;
}

/// One line of a panel tab: a round icon, a title with a detail line, and
/// an action on the right.
class PanelRow extends StatelessWidget {
  const PanelRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.dimmed = false,
    this.subtitleLines = 2,
    this.onTap,
    this.titleColor,
    this.italicSubtitle = false,
    this.titleNote,
    this.effects,
    this.highlighted = false,
    super.key,
  });

  /// A small grey text after the title, such as a level "4/10".
  final String? titleNote;

  /// Shown instead of [subtitle], which still is what screen readers say.
  final List<RowEffect>? effects;

  /// Tints the row, for the one the player has chosen.
  final bool highlighted;

  /// Shows the detail line in italics, for flavor text.
  final bool italicSubtitle;

  /// Colour of the title, for example green for what counts now.
  final Color? titleColor;

  /// Opens the details, when the row is tapped outside its button.
  final VoidCallback? onTap;

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final Widget? trailing;

  /// How many lines the subtitle may take on a narrow phone.
  final int subtitleLines;

  /// Greys the row out, for things not reached yet.
  final bool dimmed;

  /// The least height of one row, used to size the panel to three rows.
  static const double height = 60;

  @override
  Widget build(BuildContext context) {
    final iconColor = dimmed ? Theme.of(context).colorScheme.outline : color;
    Widget row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: _row(context, iconColor),
    );
    if (highlighted) {
      row = ColoredBox(
        color: AppTheme.gain.withValues(alpha: 0.08),
        child: row,
      );
    }
    if (onTap == null) return row;
    return InkWell(onTap: onTap, child: row);
  }

  Widget _row(BuildContext context, Color iconColor) {
    return ConstrainedBox(
      // Taller when a small phone or large text needs more lines.
      constraints: const BoxConstraints(minHeight: height),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      text: title,
                      children: [
                        if (titleNote != null)
                          TextSpan(
                            // Never broken over two lines.
                            text: '  ${titleNote!.replaceAll(' ', '\u00A0')}',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: Theme.of(context).colorScheme.outline,
                            ),
                          ),
                      ],
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: dimmed
                          ? Theme.of(context).colorScheme.outline
                          : titleColor,
                    ),
                  ),
                  if (effects != null)
                    _Effects(effects!, label: subtitle, dimmed: dimmed)
                  else
                    Text(
                      subtitle,
                      maxLines: subtitleLines,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontStyle: italicSubtitle ? FontStyle.italic : null,
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}

/// The facts of a row in one line, each with its icon.
class _Effects extends StatelessWidget {
  const _Effects(this.effects, {required this.label, required this.dimmed});

  final List<RowEffect> effects;
  final String label;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final outline = Theme.of(context).colorScheme.outline;
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Wrap(
          spacing: 10,
          runSpacing: 2,
          children: [
            for (final e in effects)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (e.icon != null) ...[
                    Icon(e.icon, size: 15, color: dimmed ? outline : e.color),
                    const SizedBox(width: 2),
                  ],
                  Flexible(
                    child: Text(
                      e.text,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: dimmed || e.icon == null
                            ? outline
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// The least size of a row's button, so the buttons line up.
const Size rowButtonSize = Size(88, 38);

/// The gold "pay with game money" button.
class PriceButton extends StatelessWidget {
  const PriceButton({
    required this.label,
    required this.onPressed,
    this.icon = Icons.monetization_on_rounded,
    this.worksWhenOff = false,
    super.key,
  });

  /// A price, shown with a coin. While it can't be bought, a tap on the
  /// button is a tap of work instead, so the player keeps earning.
  PriceButton.price({
    required Money price,
    required VoidCallback? onPressed,
    Key? key,
  }) : this(
         label: price.formatCompact(),
         icon: null,
         onPressed: onPressed,
         worksWhenOff: true,
         key: key,
       );

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  /// Whether a tap on the button while it is off earns like a tap on the
  /// work area, instead of reaching the row under it.
  final bool worksWhenOff;

  @override
  Widget build(BuildContext context) {
    final button = PressScale(enabled: onPressed != null, child: _button());
    if (onPressed != null || !worksWhenOff) return button;
    return Consumer(
      builder: (context, ref, child) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (details) => work(ref, details.globalPosition),
        child: child,
      ),
      child: button,
    );
  }

  Widget _button() {
    final style = FilledButton.styleFrom(
      backgroundColor: AppTheme.gold,
      foregroundColor: const Color(0xFF5A3A00),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      minimumSize: rowButtonSize,
      tapTargetSize: MaterialTapTargetSize.padded,
      textStyle: const TextStyle(
        fontFamily: AppTheme.fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w900,
      ),
    );
    if (icon == null) {
      return FilledButton(
        style: style,
        onPressed: onPressed,
        child: Text(label),
      );
    }
    return FilledButton.icon(
      style: style,
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }
}

/// Shrinks [child] a little while a finger is on it, and springs back.
class PressScale extends StatefulWidget {
  const PressScale({required this.child, this.enabled = true, super.key});

  final Widget child;
  final bool enabled;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  void _press(bool pressed) {
    if (_pressed != pressed) setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    final pressed = _pressed && widget.enabled;
    return Listener(
      onPointerDown: (_) => _press(true),
      onPointerUp: (_) => _press(false),
      onPointerCancel: (_) => _press(false),
      child: AnimatedScale(
        scale: pressed ? 0.9 : 1,
        duration: Duration(milliseconds: pressed ? 70 : 260),
        curve: pressed ? Curves.easeOut : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// Says that something is done, like "Owned".
class DoneBadge extends StatelessWidget {
  const DoneBadge(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_rounded, size: 16, color: AppTheme.gain),
          const SizedBox(width: 4),
          _BadgeText(label, color: AppTheme.gain),
        ],
      ),
    );
  }
}

/// A lock and what opens something, like "Junior".
class LockBadge extends StatelessWidget {
  const LockBadge(this.label, {this.icon = Icons.lock_rounded, super.key});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: colors.outline),
          const SizedBox(width: 4),
          _BadgeText(label, color: colors.outline),
        ],
      ),
    );
  }
}

/// The text of a badge. A long one, such as a job in Russian, takes two
/// lines or gets smaller, so the row keeps room for its title.
class _BadgeText extends StatelessWidget {
  const _BadgeText(this.label, {required this.color});

  final String label;
  final Color color;

  static const double _width = 116;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: _width),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.textScalerOf(context).scale(_width),
        ),
        child: Text(
          label,
          style: TextStyle(color: color, fontWeight: FontWeight.w800),
        ),
      ),
    ),
  );
}
