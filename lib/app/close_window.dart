import 'package:flutter/widgets.dart';

/// Closes the window [context] is in, unless it is closing already.
///
/// Two fingers can hit "Close" and the space around a window in the same
/// moment. A plain `pop` for both would also close the game under it and
/// leave an empty screen.
void closeWindow(BuildContext context, [Object? result]) {
  if (ModalRoute.of(context)?.isCurrent ?? false) {
    Navigator.of(context).pop(result);
  }
}
