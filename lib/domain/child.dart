/// One of the player's children.
final class Child {
  const Child({
    required this.name,
    required this.isGirl,
    this.born = 0,
    this.named = true,
  });

  /// A child the player has not named yet; [name] is only a suggestion.
  const Child.unnamed({
    required this.name,
    required this.isGirl,
    required this.born,
  }) : named = false;

  final String name;
  final bool isGirl;

  /// When it was born, in game minutes.
  final int born;

  /// Whether the player has chosen the name.
  final bool named;

  /// How many children a life can have.
  static const int most = 5;

  static const int maxNameLength = 14;

  static const List<String> girlNames = [
    'Emma', 'Olivia', 'Mia', 'Sophie', 'Lily', 'Nora', 'Alice', 'Zoe', //
    'Clara', 'Ruby', 'Hannah', 'Lucy',
  ];
  static const List<String> boyNames = [
    'Leo', 'Noah', 'Max', 'Oliver', 'Ben', 'Jack', 'Theo', 'Sam', //
    'Henry', 'Oscar', 'Lucas', 'Adam',
  ];

  /// Names to choose from, without those of the [siblings].
  static List<String> suggestions(List<Child> siblings, {required bool girl}) {
    final taken = {for (final c in siblings) c.name};
    return [
      for (final name in girl ? girlNames : boyNames)
        if (!taken.contains(name)) name,
    ];
  }

  /// What the player typed as a name that fits into the texts; null when
  /// nothing is left of it.
  static String? cleanName(String typed) {
    final name = typed
        .replaceAll(RegExp(r'[\x00-\x1F\x7F{}]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (name.isEmpty) return null;
    final letters = name.runes;
    return letters.length <= maxNameLength
        ? name
        : String.fromCharCodes(letters.take(maxNameLength)).trim();
  }

  /// [text] with the child's name and the right words for a son or a
  /// daughter in place of {Name}, {son}, {he}, {him}, {his}, {He} and {His}.
  String tell(String text) => text.replaceAllMapped(
    RegExp(r'\{(\w+)\}'),
    (m) => switch (m[1]) {
      'Name' => name,
      'son' => isGirl ? 'daughter' : 'son',
      'he' => isGirl ? 'she' : 'he',
      'him' => isGirl ? 'her' : 'him',
      'his' => isGirl ? 'her' : 'his',
      'He' => isGirl ? 'She' : 'He',
      'His' => isGirl ? 'Her' : 'His',
      _ => m[0]!,
    },
  );

  @override
  bool operator ==(Object other) =>
      other is Child &&
      other.name == name &&
      other.isGirl == isGirl &&
      other.born == born &&
      other.named == named;

  @override
  int get hashCode => Object.hash(name, isGirl, born, named);
}
