import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether this is the web version. Tests can override it.
final webVersionProvider = Provider<bool>((ref) => kIsWeb);

/// Whether this build has ads and purchases: the Store tab and their
/// settings. Off until the products and ads really exist; turn it on with
/// `--dart-define=STORE=true`. The web version never has them.
const bool storeInBuild = bool.fromEnvironment('STORE') && !kIsWeb;

/// [storeInBuild]; tests can override it.
final storeProvider = Provider<bool>((ref) => storeInBuild);

/// Whether this device runs Android or iOS, in the app or in a browser.
bool get isPhone =>
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;
