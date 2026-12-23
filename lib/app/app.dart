import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'phone_frame.dart';
import 'router.dart';
import 'theme.dart';

/// Root widget: theme and navigation for the whole app.
class TapToFreedomApp extends StatefulWidget {
  const TapToFreedomApp({super.key});

  static const String title = 'Tap to Freedom';

  @override
  State<TapToFreedomApp> createState() => _TapToFreedomAppState();
}

class _TapToFreedomAppState extends State<TapToFreedomApp> {
  final GoRouter _router = createAppRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: TapToFreedomApp.title,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      builder: kIsWeb ? (_, child) => PhoneFrame(child: child!) : null,
      routerConfig: _router,
    );
  }
}
