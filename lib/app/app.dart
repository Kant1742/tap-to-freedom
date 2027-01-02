import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../application/settings.dart';
import '../l10n/tr.dart';
import 'phone_frame.dart';
import 'router.dart';
import 'theme.dart';

/// Root widget: language, theme and navigation for the whole app.
class TapToFreedomApp extends ConsumerStatefulWidget {
  const TapToFreedomApp({super.key});

  static const String title = 'Tap to Freedom';

  @override
  ConsumerState<TapToFreedomApp> createState() => _TapToFreedomAppState();
}

class _TapToFreedomAppState extends ConsumerState<TapToFreedomApp>
    with WidgetsBindingObserver {
  final GoRouter _router = createAppRouter();

  @override
  void initState() {
    super.initState();
    appLanguage = ref.read(languageProvider);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    super.dispose();
  }

  @override
  void didChangeLocales(List<Locale>? locales) =>
      ref.invalidate(phoneLanguageProvider);

  /// Texts are looked up while widgets build, so every widget on screen
  /// has to build again.
  void _switchTo(AppLanguage language) {
    appLanguage = language;
    void rebuild(Element element) {
      element
        ..markNeedsBuild()
        ..visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(languageProvider, (_, language) => _switchTo(language));
    return MaterialApp.router(
      title: TapToFreedomApp.title,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      locale: Locale(ref.watch(languageProvider).code),
      supportedLocales: [for (final l in AppLanguage.values) Locale(l.code)],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: kIsWeb ? (_, child) => PhoneFrame(child: child!) : null,
      routerConfig: _router,
    );
  }
}
