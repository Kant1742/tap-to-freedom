import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/close_window.dart';
import '../../app/app.dart';
import '../../application/ads.dart';
import '../../application/app_version.dart';
import '../../application/links.dart';
import '../../application/platform.dart';
import '../../application/settings.dart';
import '../../application/store.dart';
import '../../application/tap_sound.dart';
import '../play/tap_sound_window.dart';
import '../play/welcome.dart';
import '../../l10n/tr.dart';

/// What the play screen should do after Settings closes.
enum SettingsResult { showTips }

/// Sound, vibration, ad privacy, purchases, a fresh start and credits. The
/// game waits while this screen is open.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const String path = '/settings';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);
    final ads = ref.watch(adControllerProvider);
    final store = ref.watch(storeControllerProvider);
    final storeName = Theme.of(context).platform == TargetPlatform.iOS
        ? tr('the App Store')
        : tr('Google Play');
    final web = ref.watch(webVersionProvider);
    final hasStore = ref.watch(storeProvider);
    final version = ref.watch(appVersionProvider).value;

    return Scaffold(
      appBar: AppBar(title: Text(tr('Settings'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _Header(tr('Language')),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: SegmentedButton<AppLanguage>(
              key: const Key('setting-language'),
              segments: [
                for (final language in AppLanguage.values)
                  ButtonSegment(value: language, label: Text(language.label)),
              ],
              selected: {ref.watch(languageProvider)},
              onSelectionChanged: (chosen) =>
                  controller.setLanguage(chosen.first),
            ),
          ),
          _Header(tr('Sound and feel')),
          SwitchListTile(
            key: const Key('setting-sound'),
            secondary: const Icon(Icons.volume_up_rounded),
            title: Text(tr('Sound')),
            subtitle: Text(tr('Taps, fanfares and other effects')),
            value: settings.sound,
            onChanged: controller.setSound,
          ),
          ListTile(
            key: const Key('setting-tap-sound'),
            leading: const Icon(Icons.music_note_rounded),
            title: Text(tr('Tap sound')),
            subtitle: Text(tr((settings.tapSound ?? TapSound.original).label)),
            trailing: const Icon(Icons.chevron_right_rounded),
            enabled: settings.sound,
            onTap: () => showTapSoundDialog(context),
          ),
          // Of all browsers, only those on Android can vibrate.
          if (!web || defaultTargetPlatform == TargetPlatform.android)
            SwitchListTile(
              key: const Key('setting-vibration'),
              secondary: const Icon(Icons.vibration_rounded),
              title: Text(tr('Vibration')),
              subtitle: Text(tr('A buzz when you tap, get promoted or win')),
              value: settings.vibration,
              onChanged: controller.setVibration,
            ),
          if (hasStore) ...[
            _Header(tr('Ads and purchases')),
            ListTile(
              key: const Key('setting-ad-privacy'),
              leading: const Icon(Icons.privacy_tip_rounded),
              title: Text(tr('Ad privacy')),
              subtitle: Text(
                ads.privacyOptions
                    ? tr('Choose whether ads may use your data')
                    : tr('Ads are not available on this device'),
              ),
              enabled: ads.privacyOptions,
              onTap: ref.read(adControllerProvider.notifier).showPrivacyOptions,
            ),
            ListTile(
              key: const Key('setting-restore'),
              leading: const Icon(Icons.restore_rounded),
              title: Text(tr('Restore purchases')),
              subtitle: Text(
                store.status == StoreStatus.ready
                    ? store.message ??
                          tr('Get back items you bought before, for free')
                    : tr('Opens once the app is in {store}', {
                        'store': storeName,
                      }),
              ),
              enabled: store.status == StoreStatus.ready,
              onTap: ref.read(storeControllerProvider.notifier).restore,
            ),
          ],
          _Header(tr('Game')),
          ListTile(
            key: const Key('setting-tips'),
            leading: const Icon(Icons.lightbulb_rounded),
            title: Text(tr('Show the tips again')),
            onTap: () => closeWindow(context, SettingsResult.showTips),
          ),
          ListTile(
            key: const Key('setting-new-life'),
            leading: Icon(
              Icons.restart_alt_rounded,
              color: Theme.of(context).colorScheme.error,
            ),
            title: Text(tr('Start a new life')),
            subtitle: Text(
              hasStore
                  ? tr(
                      'End this life and choose a new one. Settings and '
                      'purchases stay.',
                    )
                  : tr('End this life and choose a new one. Settings stay.'),
            ),
            onTap: () => _confirmNewLife(context, ref),
          ),
          _Header(tr('About')),
          ListTile(
            leading: const Icon(Icons.info_rounded),
            title: const Text(TapToFreedomApp.title),
            subtitle: Text(version ?? ''),
          ),
          ListTile(
            leading: const Icon(Icons.favorite_rounded),
            title: Text(tr('Credits')),
            subtitle: Text(
              tr(
                'Game, art and sounds made for Tap to Freedom. Font: Nunito '
                'by Vernon Adams and others (SIL Open Font License). Market '
                'history: Robert Shiller\'s U.S. stock, bond and price data.',
              ),
            ),
          ),
          ListTile(
            key: const Key('setting-privacy-policy'),
            leading: const Icon(Icons.policy_rounded),
            title: Text(tr('Privacy policy')),
            subtitle: Text(tr('Opens in your browser')),
            onTap: () => _openPrivacyPolicy(context, ref),
          ),
          ListTile(
            key: const Key('setting-licenses'),
            leading: const Icon(Icons.description_rounded),
            title: Text(tr('Open-source licenses')),
            onTap: () => showLicensePage(
              context: context,
              applicationName: TapToFreedomApp.title,
              applicationVersion: version,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openPrivacyPolicy(BuildContext context, WidgetRef ref) async {
    final opened = await ref.read(openLinkProvider)(privacyPolicyUrl);
    if (opened || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(tr('Could not open {link}', {'link': privacyPolicyUrl})),
      ),
    );
  }

  Future<void> _confirmNewLife(BuildContext context, WidgetRef ref) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Start a new life?')),
        content: Text(
          tr(
            'Your money, career, investments and stats in this life will be '
            'gone for good. Achievements start over too. Only a life that '
            'reached its end gives experience to the next one.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => closeWindow(context, false),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            key: const Key('confirm-new-life'),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => closeWindow(context, true),
            child: Text(tr('Start over')),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;
    await ref.read(welcomeProvider.notifier).startNewLife();
    if (context.mounted) closeWindow(context);
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        color: Theme.of(context).colorScheme.primary,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}
