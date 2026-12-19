import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/app_version.dart';
import '../logic/crash_log.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import '../storage/pc_bridge_store.dart';
import '../storage/weekly_send_store.dart';
import 'backup_screen.dart';
import 'legal_screen.dart';
import 'people_screen.dart';
import 'security_sheet.dart';
import 'theme_sheet.dart';

/// Paramètres : affichage et sécurité, journal et envoi au PC, informations légales.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.items,
    required this.settings,
    this.papers,
    this.crashLog,
    this.pcBridge,
    this.weeklySend,
  });

  final ItemsController items;
  final SettingsController settings;
  final PapersController? papers;
  final CrashLog? crashLog;
  final PcBridgeStore? pcBridge;
  final WeeklySendStore? weeklySend;

  Widget _header(BuildContext pContext, String pText) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: Text(pText, style: Theme.of(pContext).textTheme.labelLarge),
  );

  Widget _push(
    BuildContext pContext, {
    required Key pKey,
    required IconData pIcon,
    required String pTitle,
    required WidgetBuilder pBuilder,
    String? pSubtitle,
  }) => ListTile(
    key: pKey,
    leading: Icon(pIcon),
    title: Text(pTitle),
    subtitle: pSubtitle == null ? null : Text(pSubtitle),
    trailing: const Icon(Icons.chevron_right),
    onTap: () => Navigator.of(pContext).push(MaterialPageRoute<void>(builder: pBuilder)),
  );

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.settingsTitle)),
      body: ListView(
        children: [
          _header(pContext, vTexts.settingsDisplay),
          ListTile(
            key: const Key('settings-theme'),
            leading: const Icon(Icons.brightness_6_outlined),
            title: Text(vTexts.themeTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showThemeSheet(pContext, settings),
          ),
          ListTile(
            key: const Key('settings-lock'),
            leading: const Icon(Icons.lock_outline),
            title: Text(vTexts.menuLock),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showSecuritySheet(pContext, settings),
          ),
          _push(
            pContext,
            pKey: const Key('settings-people'),
            pIcon: Icons.groups_outlined,
            pTitle: vTexts.peopleTitle,
            pBuilder: (_) => PeopleScreen(settings: settings),
          ),
          _header(pContext, vTexts.settingsJournal),
          _push(
            pContext,
            pKey: const Key('settings-journal'),
            pIcon: Icons.receipt_long_outlined,
            pTitle: vTexts.settingsJournal,
            pSubtitle: vTexts.settingsJournalHint,
            pBuilder: (_) => BackupScreen(
              items: items,
              papers: papers,
              settings: settings,
              crashLog: crashLog,
              pcBridge: pcBridge,
              weeklySend: weeklySend,
            ),
          ),
          _header(pContext, vTexts.settingsInfo),
          _push(
            pContext,
            pKey: const Key('settings-legal'),
            pIcon: Icons.gavel_outlined,
            pTitle: vTexts.legalTitle,
            pBuilder: (_) => const LegalScreen(),
          ),
          ListTile(
            key: const Key('settings-licenses'),
            leading: const Icon(Icons.description_outlined),
            title: Text(vTexts.settingsLicenses),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showLicensePage(
              context: pContext,
              applicationName: vTexts.appTitle,
              applicationVersion: appVersion,
            ),
          ),
          ListTile(
            key: const Key('settings-version'),
            leading: const Icon(Icons.info_outline),
            title: Text(vTexts.settingsVersion),
            subtitle: const Text(appVersionFull),
          ),
        ],
      ),
    );
  }
}
