import 'package:material_ui/material_ui.dart';

/// Keeps the game phone-shaped in a wide browser window: a column in the
/// middle with a quiet background around it. Narrow windows are filled.
class PhoneFrame extends StatelessWidget {
  const PhoneFrame({required this.child, super.key});

  final Widget child;

  static const double width = 480;
  static const double maxHeight = 960;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width <= width) return child;
    final tall = media.size.height > maxHeight;
    final size = Size(width, tall ? maxHeight : media.size.height);
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(
        child: SizedBox.fromSize(
          size: size,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(tall ? 28 : 0),
            child: MediaQuery(
              data: media.copyWith(size: size),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
