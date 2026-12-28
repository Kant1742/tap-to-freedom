import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/money.dart';

/// One floating +$X, shown where the player tapped.
@immutable
class Floater {
  const Floater(
    this.id,
    this.position,
    this.amount, {
    this.note,
    this.tired = false,
  });

  final int id;
  final Offset position;
  final Money amount;

  /// Whether the tap paid less for lack of energy.
  final bool tired;

  /// Shown instead of the amount when the tap earned nothing, such as
  /// "Asleep".
  final String? note;
}

/// Visual feedback for working: the floating amounts and a tap counter the
/// character uses to bounce. Kept apart from the game state so animations
/// never rebuild the rest of the screen.
class WorkFeedback extends ChangeNotifier {
  /// More than this many floaters at once would only add clutter and work.
  static const int maxFloaters = 12;

  final List<Floater> _floaters = [];
  int _nextId = 0;

  List<Floater> get floaters => List.unmodifiable(_floaters);

  /// Counts taps; the character listens to it to bounce.
  final ValueNotifier<int> taps = ValueNotifier(0);

  void worked(Offset position, Money amount, {bool tired = false}) {
    _add(Floater(_nextId++, position, amount, tired: tired));
    taps.value++;
  }

  /// A tap that earned nothing: shows [note], such as "Asleep".
  void noWork(Offset position, String note) {
    _add(Floater(_nextId++, position, Money.zero, note: note));
  }

  void _add(Floater floater) {
    if (_floaters.length >= maxFloaters) _floaters.removeAt(0);
    _floaters.add(floater);
    notifyListeners();
  }

  void remove(int id) {
    _floaters.removeWhere((f) => f.id == id);
    notifyListeners();
  }

  @override
  void dispose() {
    taps.dispose();
    super.dispose();
  }
}

final workFeedbackProvider = Provider<WorkFeedback>((ref) {
  final feedback = WorkFeedback();
  ref.onDispose(feedback.dispose);
  return feedback;
});
