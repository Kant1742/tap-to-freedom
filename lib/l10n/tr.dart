import 'russian/russian.dart';

/// A language the game can be played in.
enum AppLanguage {
  english('en', 'English'),
  russian('ru', 'Русский');

  const AppLanguage(this.code, this.label);

  /// The language code phones and save files use.
  final String code;

  /// The language's name for itself, shown in Settings.
  final String label;

  /// The language with this [code]; null when the game does not have it.
  static AppLanguage? of(String? code) {
    for (final language in values) {
      if (language.code == code) return language;
    }
    return null;
  }
}

/// The language every text is shown in right now. Set by the app only.
AppLanguage appLanguage = AppLanguage.english;

/// [english] in the language of the game.
///
/// The English text in the code is the key: Russian is looked up by it in
/// `lib/l10n/russian/`. A text without a translation stays English, and
/// `test/l10n/` fails.
///
/// Texts can hold placeholders, in both languages:
/// - `{name}` becomes the argument called name;
/// - `{days|day|days}` picks the form that fits the number: one or many in
///   English, and the forms for 1, 2 and 5 in Russian (день, дня, дней);
/// - `{girl|his|her}` picks the second word when the argument is true.
String tr(String english, [Map<String, Object> args = const {}]) {
  final text = switch (appLanguage) {
    AppLanguage.english => english,
    AppLanguage.russian => russianTexts[english] ?? english,
  };
  return args.isEmpty ? text : fill(text, args, appLanguage);
}

final RegExp _placeholder = RegExp(r'\{(\w+)((?:\|[^{}|]*)*)\}');

/// Puts [args] into the placeholders of [text]; see [tr]. Placeholders
/// without an argument stay as they are.
String fill(String text, Map<String, Object> args, AppLanguage language) =>
    text.replaceAllMapped(_placeholder, (m) {
      final value = args[m[1]];
      if (value == null) return m[0]!;
      if (m[2]!.isEmpty) return '$value';
      final forms = m[2]!.substring(1).split('|');
      final index = switch (value) {
        final bool second => second ? 1 : 0,
        final int n => pluralForm(n, language),
        _ => 0,
      };
      return forms[index < forms.length ? index : forms.length - 1];
    });

/// Which plural form fits [n]: 0 or 1 in English; 0 (один день), 1 (два
/// дня) or 2 (пять дней) in Russian.
int pluralForm(int n, AppLanguage language) {
  final abs = n.abs();
  if (language == AppLanguage.english) return abs == 1 ? 0 : 1;
  final tens = abs % 100;
  final ones = abs % 10;
  if (tens >= 11 && tens <= 14) return 2;
  if (ones == 1) return 0;
  return ones >= 2 && ones <= 4 ? 1 : 2;
}

/// [value] with [digits] decimals, the way the language writes them.
String decimal(num value, int digits) {
  final text = value.toStringAsFixed(digits);
  return appLanguage == AppLanguage.russian
      ? text.replaceFirst('.', ',')
      : text;
}

/// [value] in groups of three digits: `1,234,567`, or `1 234 567` in
/// Russian. The spaces never break a line.
String grouped(int value) {
  final separator = appLanguage == AppLanguage.russian ? '\u00A0' : ',';
  final digits = '${value.abs()}';
  final buffer = StringBuffer(value < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(separator);
    buffer.write(digits[i]);
  }
  return buffer.toString();
}
