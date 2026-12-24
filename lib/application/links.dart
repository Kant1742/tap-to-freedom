import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// The public privacy policy, published from docs/privacy-policy.md.
final Uri privacyPolicyUrl = Uri.parse(
  'https://kant-studio.web.app/tap-to-freedom/privacy',
);

/// Opens a web page in the browser and returns whether that worked. Tests
/// can override it.
final openLinkProvider = Provider<Future<bool> Function(Uri)>((ref) {
  return (url) async {
    try {
      return await launchUrl(url, mode: LaunchMode.externalApplication);
    } on Object catch (e) {
      debugPrint('Could not open $url: $e');
      return false;
    }
  };
});
