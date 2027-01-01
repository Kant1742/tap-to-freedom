import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../domain/money.dart';
import '../widgets/tap_field.dart';

/// [text] with its first letter as a capital.
String capitalized(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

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
    super.key,
  });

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
  static const double height = 62;

  @override
  Widget build(BuildContext context) {
    final iconColor = dimmed ? Theme.of(context).colorScheme.outline : color;
    final row = _row(context, iconColor);
    if (onTap == null) return row;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: row,
    );
  }

  Widget _row(BuildContext context, Color iconColor) {
    return ConstrainedBox(
      // Taller when a small phone or large text needs more lines.
      constraints: const BoxConstraints(minHeight: height),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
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
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: dimmed
                          ? Theme.of(context).colorScheme.outline
                          : titleColor,
                    ),
                  ),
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
      padding: const EdgeInsets.symmetric(horizontal: 14),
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

/// A small pill that says something is done, like "Owned".
class DoneBadge extends StatelessWidget {
  const DoneBadge(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.gain.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_rounded, size: 16, color: AppTheme.gain),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.gain,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// A grey pill with a lock, saying what opens something, like "Junior".
class LockBadge extends StatelessWidget {
  const LockBadge(this.label, {this.icon = Icons.lock_rounded, super.key});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: colors.outline),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: colors.outline,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
