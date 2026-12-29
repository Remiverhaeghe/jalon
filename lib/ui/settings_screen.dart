import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'demo_mode.dart';
import '../l10n/gen/app_localizations.dart';
import '../logic/activity_log.dart';
import '../logic/app_version.dart';
import '../logic/crash_log.dart';
import '../logic/diagnostic_files.dart';
import '../logic/pc_bridge.dart';
import '../net/pc_link.dart';
import '../state/consultation_mode.dart';
import '../state/erase_all.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import '../storage/pc_bridge_store.dart';
import '../storage/weekly_send_store.dart';
import 'activity_screen.dart';
import 'app_health_screen.dart';
import 'backup_screen.dart';
import 'diagnostics.dart';
import 'erase_all_dialog.dart';
import 'legal_screen.dart';
import 'pc_bridge_dialog.dart';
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
    this.pcLink = const HttpPcLink(),
  });

  final ItemsController items;
  final SettingsController settings;
  final PapersController? papers;
  final CrashLog? crashLog;
  final PcBridgeStore? pcBridge;
  final WeeklySendStore? weeklySend;
  final PcLink pcLink;

  /// Efface tout ce qui a été saisi, après une confirmation écrite.
  Future<void> _erase(BuildContext pContext) async {
    final vTexts = AppLocalizations.of(pContext);
    final vMessenger = ScaffoldMessenger.of(pContext);
    if (!await confirmEraseAll(pContext)) {
      return;
    }
    await eraseAllData(items: items, papers: papers, settings: settings);
    noteActivity('donnees', 'Tout effacé depuis les réglages');
    vMessenger.showSnackBar(SnackBar(content: Text(vTexts.eraseDone)));
  }

  /// Dépose le journal de l'appli et celui des plantages sur le PC, sans le reste des données.
  Future<void> _sendLog(BuildContext pContext, PcBridgeStore pStore) async {
    final vTexts = AppLocalizations.of(pContext);
    final vMessenger = ScaffoldMessenger.of(pContext);
    final vNow = items.now;
    final vFiles = <String, String>{
      for (final vFile in diagnosticTexts(
        pLog: ActivityLog.current,
        pNow: vNow,
        pFacts: reportFacts(items, papers, settings),
        pCrashLines: crashLog?.lines ?? const [],
      ).entries)
        bridgeFileName(vFile.key, 'txt', vNow): vFile.value,
    };
    if (vFiles.isEmpty) {
      vMessenger.showSnackBar(SnackBar(content: Text(vTexts.logSendNothing)));

      return;
    }
    final vBridge = await readyPcBridge(pContext, pStore);
    if (vBridge == null) {
      return;
    }
    var vSent = 0;
    String? vError;
    for (final vFile in vFiles.entries) {
      try {
        await pcLink.send(vBridge, vFile.key, utf8.encode(vFile.value));
        vSent++;
      } on PcLinkException catch (pError) {
        vError = pError.reason;
        break;
      }
    }
    noteActivity(
      'pont',
      vError == null ? 'journal : $vSent fichier(s) déposé(s)' : 'envoi du journal arrêté',
    );
    vMessenger.showSnackBar(
      SnackBar(content: Text(vError == null ? vTexts.pcSent(vSent) : vTexts.pcFailed(vError))),
    );
  }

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
            onTap: () => showThemeSheet(pContext, settings),
          ),
          ValueListenableBuilder<bool>(
            valueListenable: ConsultationMode.listenable,
            builder: (pBuilder, pActive, _) => SwitchListTile(
              key: const Key('settings-consultation'),
              secondary: const Icon(Icons.visibility_outlined),
              title: Text(vTexts.consultationTitle),
              subtitle: Text(vTexts.consultationHint),
              value: pActive,
              onChanged: (pValue) => ConsultationMode.active = pValue,
            ),
          ),
          ListenableBuilder(
            listenable: items,
            builder: (pBuilder, _) => items.allItems.isEmpty
                ? ListTile(
                    key: const Key('settings-demo'),
                    leading: const Icon(Icons.auto_awesome_outlined),
                    title: Text(vTexts.demoTitle),
                    subtitle: Text(vTexts.demoHint),
                    onTap: () => items.loadDemo(),
                  )
                : const SizedBox.shrink(),
          ),
          ListTile(
            key: const Key('settings-demo-full'),
            leading: const Icon(Icons.slideshow_outlined),
            title: Text(vTexts.demoFullTitle),
            subtitle: Text(vTexts.demoFullHint),
            onTap: () => openDemo(pContext),
          ),
          ListTile(
            key: const Key('settings-lock'),
            leading: const Icon(Icons.lock_outline),
            title: Text(vTexts.menuLock),
            onTap: () => showSecuritySheet(pContext, settings),
          ),
          _push(
            pContext,
            pKey: const Key('settings-people'),
            pIcon: Icons.groups_outlined,
            pTitle: vTexts.peopleTitle,
            pBuilder: (_) => PeopleScreen(settings: settings),
          ),
          _header(pContext, vTexts.settingsData),
          _push(
            pContext,
            pKey: const Key('settings-journal'),
            pIcon: Icons.receipt_long_outlined,
            pTitle: vTexts.settingsJournal,
            pSubtitle: vTexts.settingsJournalHint,
            pBuilder: (_) => ActivityScreen(
              log: ActivityLog.current,
              settings: settings,
              facts: reportFacts(items, papers, settings),
              crashLines: crashLog?.lines ?? const [],
              checks: selfChecks(items, papers),
              clock: () => items.now,
            ),
          ),
          _push(
            pContext,
            pKey: const Key('settings-backup'),
            pIcon: Icons.backup_outlined,
            pTitle: vTexts.settingsBackup,
            pSubtitle: vTexts.settingsBackupHint,
            pBuilder: (_) => BackupScreen(
              items: items,
              papers: papers,
              settings: settings,
              crashLog: crashLog,
              pcBridge: pcBridge,
              weeklySend: weeklySend,
            ),
          ),
          _push(
            pContext,
            pKey: const Key('settings-health'),
            pIcon: Icons.health_and_safety_outlined,
            pTitle: vTexts.appHealthTitle,
            pBuilder: (_) =>
                AppHealthScreen(now: items.now, papers: papers, weeklySend: weeklySend),
          ),
          ValueListenableBuilder<bool>(
            valueListenable: ConsultationMode.listenable,
            builder: (pBuilder, pActive, _) => ListTile(
              key: const Key('settings-erase'),
              enabled: !pActive,
              leading: Icon(
                Icons.delete_forever_outlined,
                color: Theme.of(pContext).colorScheme.error,
              ),
              title: Text(vTexts.eraseTitle),
              subtitle: Text(vTexts.eraseHint),
              onTap: () => _erase(pContext),
            ),
          ),
          if (pcBridge case final PcBridgeStore vStore when !kIsWeb)
            ListTile(
              key: const Key('settings-send-log'),
              leading: const Icon(Icons.computer),
              title: Text(vTexts.logSendTitle),
              subtitle: Text(vTexts.logSendHint),
              onTap: () => _sendLog(pContext, vStore),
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
