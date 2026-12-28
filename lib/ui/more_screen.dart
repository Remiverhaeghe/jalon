import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/crash_log.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import '../storage/pc_bridge_store.dart';
import '../storage/weekly_send_store.dart';
import 'money_overview_screen.dart';
import 'move_screen.dart';
import 'papers_screen.dart';
import 'privacy_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';

/// Onglet Plus : papiers et recherche, puis Paramètres (sauvegarde, journal et santé y sont).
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
          if (vSettings != null)
            _tile(
              pContext,
              pKey: const Key('more-money'),
              pIcon: Icons.account_balance_wallet_outlined,
              pTitle: vTexts.moneyOverviewTitle,
              pBuilder: (_) => MoneyOverviewScreen(settings: vSettings, now: items.now),
            ),
          if (papers case final PapersController vPapers)
            _tile(
              pContext,
              pKey: const Key('more-papers'),
              pIcon: Icons.folder_copy_outlined,
              pTitle: vTexts.papersTitle,
              pBuilder: (_) => PapersScreen(
                papers: vPapers,
                settings: vSettings,
                items: items,
                pcBridge: pcBridge,
                weeklySend: weeklySend,
              ),
            ),
          if (vSettings != null)
            _tile(
              pContext,
              pKey: const Key('more-move'),
              pIcon: Icons.local_shipping_outlined,
              pTitle: vTexts.moveTitle,
              pBuilder: (_) => MoveScreen(settings: vSettings),
            ),
          _tile(
            pContext,
            pKey: const Key('more-privacy'),
            pIcon: Icons.privacy_tip_outlined,
            pTitle: vTexts.privacyTitle,
            pBuilder: (_) => const PrivacyScreen(),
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
