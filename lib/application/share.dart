import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

/// Opens the phone's own share menu with a picture, and returns whether that
/// worked. [from] is the button, which the menu points at on an iPad. The
/// game itself sends the picture nowhere. Tests can override it.
typedef SharePicture = Future<bool> Function(
  Uint8List png, {
  required String text,
  Rect? from,
});

final sharePictureProvider = Provider<SharePicture>((ref) {
  return (png, {required text, from}) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(png, mimeType: 'image/png')],
          fileNameOverrides: const ['tap-to-freedom-life.png'],
          text: text,
          sharePositionOrigin: from,
        ),
      );
      return true;
    } on Object catch (e) {
      debugPrint('Could not share the picture: $e');
      return false;
    }
  };
});
