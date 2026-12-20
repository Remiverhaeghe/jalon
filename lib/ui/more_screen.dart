import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/crash_log.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import '../storage/pc_bridge_store.dart';
import '../storage/weekly_send_store.dart';
import 'app_health_screen.dart';
import 'backup_screen.dart';
import 'reviews_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';
import 'statements_screen.dart';

/// Onglet Plus : bilans et outils, données, puis Paramètres.
class MoreScreen extends StatelessWidget {
  const MoreScreen({
    super.key,
    required this.items,
    this.settings,
    this.papers,
    this.crashLog,
    this.pcBridge,
    this.weeklySend,
  });

  final ItemsController items;
  final SettingsController? settings;
  final PapersController? papers;
  final CrashLog? crashLog;
  final PcBridgeStore? pcBridge;
  final WeeklySendStore? weeklySend;

  Widget _tile(
    BuildContext pContext, {
    required Key pKey,
    required IconData pIcon,
    required String pTitle,
    required WidgetBuilder pBuilder,
  }) => ListTile(
    key: pKey,
    leading: Icon(pIcon),
    title: Text(pTitle),
    trailing: const Icon(Icons.chevron_right),
    onTap: () => Navigator.of(pContext).push(MaterialPageRoute<void>(builder: pBuilder)),
  );

  Widget _header(BuildContext pContext, String pText) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: Text(pText, style: Theme.of(pContext).textTheme.labelLarge),
  );

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vSettings = settings;

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.navMore)),
      body: ListView(
        children: [
          _header(pContext, vTexts.moreTools),
          _tile(
            pContext,
            pKey: const Key('more-search'),
            pIcon: Icons.search,
            pTitle: vTexts.globalSearchTitle,
            pBuilder: (_) => SearchScreen(items: items, papers: papers, settings: vSettings),
          ),
          _tile(
            pContext,
            pKey: const Key('more-reviews'),
            pIcon: Icons.insights_outlined,
            pTitle: vTexts.reviewsOpen,
            pBuilder: (_) => ReviewsScreen(items: items, settings: vSettings, papers: papers),
          ),
          _tile(
            pContext,
            pKey: const Key('more-statements'),
            pIcon: Icons.account_balance_outlined,
            pTitle: vTexts.statementsTitle,
            pBuilder: (_) => StatementsScreen(items: items, settings: vSettings, papers: papers),
          ),
          _header(pContext, vTexts.moreData),
          _tile(
            pContext,
            pKey: const Key('more-backup'),
            pIcon: Icons.save_alt,
            pTitle: vTexts.backupTitle,
            pBuilder: (_) => BackupScreen(
              items: items,
              papers: papers,
              settings: vSettings,
              crashLog: crashLog,
              pcBridge: pcBridge,
              weeklySend: weeklySend,
            ),
          ),
          _tile(
            pContext,
            pKey: const Key('more-health'),
            pIcon: Icons.health_and_safety_outlined,
            pTitle: vTexts.appHealthTitle,
            pBuilder: (_) =>
                AppHealthScreen(now: items.now, papers: papers, weeklySend: weeklySend),
          ),
          const Divider(height: 32),
          if (vSettings != null)
            _tile(
              pContext,
              pKey: const Key('more-settings'),
              pIcon: Icons.settings_outlined,
              pTitle: vTexts.settingsTitle,
              pBuilder: (_) => SettingsScreen(
                items: items,
                settings: vSettings,
                papers: papers,
                crashLog: crashLog,
                pcBridge: pcBridge,
                weeklySend: weeklySend,
              ),
            ),
        ],
      ),
    );
  }
}
