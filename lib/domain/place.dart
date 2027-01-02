import '../l10n/tr.dart';

/// A place to live. Choosing one is the first big decision of a life, and
/// it holds until the end of it.
final class PlaceSpec {
  const PlaceSpec({
    required this.id,
    required this.name,
    required this.flavor,
    this.tapPercent = 100,
    this.spendingPercent = 100,
    this.happinessBase = 0,
    this.far = true,
  });

  /// Stable id stored in save files. Never change it once released.
  final String id;
  final String name;

  /// One line about living there.
  final String flavor;

  /// Money per tap and living costs, in percent of the usual.
  final int tapPercent;
  final int spendingPercent;

  /// Added to the point happiness drifts to by itself, in points.
  final int happinessBase;

  /// Whether the family is far away.
  final bool far;

  /// What living there changes, one line each, and whether it is good.
  List<(String, bool)> get effects => [
    if (tapPercent != 100)
      (tr('{percent}% per tap', {'percent': _signed(tapPercent - 100)}), true),
    if (spendingPercent != 100)
      (
        tr('{percent}% living costs', {
          'percent': _signed(spendingPercent - 100),
        }),
        spendingPercent < 100,
      ),
    if (happinessBase > 0) (tr('Life feels happier'), true),
    if (happinessBase < 0) (tr('You get homesick'), false),
  ];

  static String _signed(int percent) => percent > 0 ? '+$percent' : '$percent';
}

const String cityPlaceId = 'city';
const String abroadPlaceId = 'abroad';
const String familyPlaceId = 'family';

const List<PlaceSpec> defaultPlaces = [
  PlaceSpec(
    id: cityPlaceId,
    name: 'The big city',
    flavor: 'Everyone is in a hurry, so you hurry too.',
    tapPercent: 115,
    spendingPercent: 130,
  ),
  PlaceSpec(
    id: abroadPlaceId,
    name: 'Abroad',
    flavor: 'Nobody can say your name, but the pay is good.',
    tapPercent: 125,
    spendingPercent: 130,
    happinessBase: -20,
  ),
  PlaceSpec(
    id: familyPlaceId,
    name: 'Near your family',
    flavor: 'Lunch is on Sunday at one. It is not optional.',
    spendingPercent: 70,
    happinessBase: 10,
    far: false,
  ),
];
