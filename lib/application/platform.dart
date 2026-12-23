import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether this is the web version, which has no ads and no purchases.
/// Tests can override it.
final webVersionProvider = Provider<bool>((ref) => kIsWeb);

/// Whether this device runs Android or iOS, in the app or in a browser.
bool get isPhone =>
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;
