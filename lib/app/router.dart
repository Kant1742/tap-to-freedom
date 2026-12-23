import 'package:go_router/go_router.dart';

import '../features/play/play_screen.dart';
import '../features/settings/settings_screen.dart';

/// All screens of the app. New screens are added here as routes. Each app
/// gets its own router, so it always opens on the game.
GoRouter createAppRouter() => GoRouter(
  // In a browser the address may still say /settings after a reload.
  overridePlatformDefaultLocation: true,
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (context, state) => const PlayScreen()),
    GoRoute(
      path: SettingsScreen.path,
      builder: (context, state) => const SettingsScreen(),
    ),
  ],
);
