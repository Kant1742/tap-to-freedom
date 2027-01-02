import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/application/tap_sound.dart';
import 'package:tap_to_freedom/domain/achievement.dart';
import 'package:tap_to_freedom/domain/career.dart';
import 'package:tap_to_freedom/domain/game_config.dart';
import 'package:tap_to_freedom/domain/life.dart';
import 'package:tap_to_freedom/domain/life_deeds.dart';
import 'package:tap_to_freedom/domain/life_story.dart';
import 'package:tap_to_freedom/domain/life_event.dart';
import 'package:tap_to_freedom/domain/money.dart';
import 'package:tap_to_freedom/domain/store_product.dart';
import 'package:tap_to_freedom/domain/venture.dart';
import 'package:tap_to_freedom/features/play/panel/game_panel.dart';
import 'package:tap_to_freedom/features/play/tips.dart';
import 'package:tap_to_freedom/l10n/russian/family.dart';
import 'package:tap_to_freedom/l10n/russian/life_story.dart';
import 'package:tap_to_freedom/l10n/russian/russian.dart';
import 'package:tap_to_freedom/l10n/tr.dart';

/// Every text the rules of the game hold.
Iterable<String> _storyTexts() sync* {
  const config = GameConfig();
  for (final role in careerLadder) {
    yield role.name;
  }
  for (final s in config.scenarios) {
    yield* [s.name, s.tagline, s.intro, s.startLabel, s.goal];
    yield* [?s.conditions?.label, ...?s.conditions?.notes];
  }
  for (final LifeEventSpec e in config.events) {
    yield* [e.title, e.text];
    for (final c in e.choices) {
      yield c.label;
      for (final o in c.outcomes) {
        yield* [o.text, ?o.right, ?o.wrong];
      }
    }
  }
  for (final p in config.places) {
    yield* [p.name, p.flavor];
  }
  for (final u in config.upgrades) {
    yield* [u.name, u.description];
  }
  for (final i in config.items) {
    yield* [i.name, i.description];
  }
  for (final c in LifeCategory.values) {
    yield c.label;
  }
  for (final o in config.lifeOptions) {
    yield* [o.name, o.description];
    if (o.farFromFamily case (final name, final text)) yield* [name, text];
  }
  for (final b in config.boosters) {
    yield* [b.name, b.description];
  }
  for (final s in config.skills) {
    yield* [s.name, s.effect];
  }
  for (final i in config.investments) {
    yield* [i.name, i.summary, i.description];
  }
  for (final g in VentureGroup.values) {
    yield* [g.title, g.offer];
  }
  for (final v in config.ventures) {
    yield* [v.name, v.description];
  }
  for (final v in config.ventures) {
    if (v.group != VentureGroup.team) yield ventureInWords(v);
  }
  for (final deed in lifeDeeds.values) {
    yield* [deed.line, ?deed.headline];
  }
  yield* ['A+', 'A', 'B', 'C', 'D', 'F'];
  for (final s in ProjectSize.values) {
    yield s.label;
  }
  for (final r in DealRisk.values) {
    yield* [r.label, r.description];
  }
  yield* projectNames.expand((sizes) => sizes).expand((names) => names);
  yield* gigNames;
  for (final a in defaultAchievements) {
    yield* [a.title, a.description];
  }
  for (final p in storeProducts) {
    yield* [p.title, p.description, p.flavor];
  }
  for (final a in adRewards) {
    yield* [a.title, a.description, a.flavor];
  }
  for (final s in TapSound.values) {
    yield* [s.label, s.description];
  }
  for (final t in PanelTab.values) {
    yield* [t.title, t.label, ...t.sections];
  }
  for (final t in firstTimeTips) {
    yield* [t.title, t.text];
  }
}

final RegExp _literal = RegExp(r"r?'((?:[^'\\\n]|\\.)*)'");
final RegExp _quoted = RegExp(r'\b(?:tr|tell)\(\s*"([^"\n]*)"');
final RegExp _call = RegExp(
  r"\b(?:tr|tell)\(\s*((?:r?'(?:[^'\\\n]|\\.)*'\s*)+)",
);

/// Every text written right inside a call of [tr] in the code.
Iterable<String> _writtenTexts() sync* {
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart') && !f.path.contains('l10n'));
  for (final file in files) {
    final code = file.readAsStringSync();
    yield* [for (final call in _quoted.allMatches(code)) call[1]!];
    for (final call in _call.allMatches(code)) {
      yield [
        for (final part in _literal.allMatches(call[1]!))
          part[1]!
              .replaceAll(r"\'", "'")
              .replaceAll(r'\$', r'$')
              .replaceAll(r'\n', '\n')
              .replaceAll(r'\u00A0', '\u00A0'),
      ].join();
    }
  }
}

Set<String> _placeholders(String text) => {
  for (final m in RegExp(r'\{(\w+)').allMatches(text)) m[1]!,
};

void main() {
  tearDown(() => appLanguage = AppLanguage.english);

  test('every text of the game has a Russian one', () {
    final missing = {
      ..._storyTexts(),
      ..._writtenTexts(),
    }.where((text) => !russianTexts.containsKey(text));
    expect(missing, isEmpty);
  });

  test('Russian texts use only placeholders the English ones have', () {
    for (final MapEntry(key: english, value: russian) in russianTexts.entries) {
      final known = _placeholders(english);
      // Events know whether their child is a daughter.
      if (russianFamily.containsKey(english) ||
          english.contains(RegExp(r'\{(son|his)\}'))) {
        known.add('girl');
      }
      // The pictures know the cases of the child, and of what was bought.
      if (russianLifeStory.containsKey(english)) {
        known.add('bought');
        if (known.contains('kid')) {
          known.addAll(['girl', 'kidNom', 'kidGen', 'kidDat', 'kidAcc']);
        }
      }
      final used = _placeholders(russian);
      expect(used.difference(known), isEmpty, reason: russian);
      for (final m in RegExp(r'\{\w+((?:\|[^{}|]*)+)\}').allMatches(russian)) {
        final forms = m[1]!.split('|').length - 1;
        final either = RegExp(r'^\{(girl|gig|bought)').hasMatch(m[0]!);
        expect(forms, either ? 2 : 3, reason: russian);
      }
    }
  });

  test('Russian numbers pick the right word', () {
    appLanguage = AppLanguage.russian;
    String days(int n) => tr('{days} {days|day|days}', {'days': n});
    expect(days(1), '1 день');
    expect(days(2), '2 дня');
    expect(days(5), '5 дней');
    expect(days(11), '11 дней');
    expect(days(14), '14 дней');
    expect(days(21), '21 день');
    expect(days(112), '112 дней');
    expect(days(1024), '1024 дня');
  });

  test('English numbers pick the right word', () {
    String days(int n) => tr('{days} {days|day|days}', {'days': n});
    expect(days(1), '1 day');
    expect(days(0), '0 days');
    expect(days(21), '21 days');
  });

  test('a daughter and a son get their own words', () {
    const text = '{Name} {girl|пришёл|пришла}. Прочитал{girl||а}.';
    String tell(String name, {required bool girl}) =>
        fill(text, {'Name': name, 'girl': girl}, AppLanguage.russian);
    expect(tell('Миша', girl: false), 'Миша пришёл. Прочитал.');
    expect(tell('Мия', girl: true), 'Мия пришла. Прочитала.');
  });

  test('money is written the Russian way', () {
    appLanguage = AppLanguage.russian;
    expect(const Money.cents(123456789).format(), '\$1\u00A0234\u00A0567,89');
    expect(const Money.dollars(1230000).formatCompact(), '\$1,23\u00A0млн');
    expect(const Money.dollars(-5000).formatCompact(), '-\$5\u00A0тыс.');
    expect(const Money.dollars(950).formatCompact(), r'$950');
  });

  test('a text without a translation stays English', () {
    appLanguage = AppLanguage.russian;
    expect(tr('No such text {n}', {'n': 3}), 'No such text 3');
  });

  test('no line of a picture is too long or has a gap in Russian', () {
    appLanguage = AppLanguage.russian;
    for (final deed in lifeDeeds.values) {
      final line = tr(deed.line, {
        'girl': true,
        'kidNom': 'младшая дочь',
        'kidGen': 'младшей дочери',
        'kidDat': 'младшей дочери',
        'kidAcc': 'младшую дочь',
      });
      expect(line, isNot(contains('{')));
      expect(line.length, lessThan(62), reason: line);
      expect(tr(deed.headline ?? '').length, lessThan(32), reason: line);
    }
  });
}
