import 'package:material_ui/material_ui.dart';

/// Bright, friendly light and dark themes with a rounded font, so the game
/// feels like a game and not a banking app.
abstract final class AppTheme {
  static const Color _seed = Color(0xFF16A34A);

  /// The game's rounded font.
  static const String fontFamily = 'Nunito';

  /// Colour for money gained (also used for the floating +$X).
  static const Color gain = Color(0xFF16A34A);

  /// Colour for money lost.
  static const Color loss = Color(0xFFDC2626);

  /// Gold for prices and the Work coin.
  static const Color gold = Color(0xFFF5B301);

  static final ThemeData light = _build(Brightness.light);
  static final ThemeData dark = _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: brightness,
    );
    return ThemeData(
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: brightness == Brightness.light
          ? const Color(0xFFF3FAF5)
          : scheme.surface,
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
