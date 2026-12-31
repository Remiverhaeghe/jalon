import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/crash_log.dart';
import '../state/consultation_mode.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import '../storage/pc_bridge_store.dart';
import '../storage/weekly_send_store.dart';
import 'analysis_screen.dart';
import 'home_screen.dart';
import 'house_screen.dart';
import 'more_screen.dart';
import 'papers_screen.dart';
import 'who_am_i_dialog.dart';

/// Cadre de l'appli : cinq onglets en bas (Aujourd'hui, Agenda, Papiers, Maison, Plus). Un onglet
/// n'est construit qu'à sa première visite, puis garde son état.
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.items,
    this.settings,
    this.papers,
    this.crashLog,
    this.pcBridge,
    this.weeklySend,
    this.askName = false,
  });

  final ItemsController items;
  final SettingsController? settings;
  final PapersController? papers;
  final CrashLog? crashLog;
  final PcBridgeStore? pcBridge;
  final WeeklySendStore? weeklySend;

  /// Pose « Qui es-tu ? » tant que le nom n'est pas connu (jamais en démonstration ni en capture).
  final bool askName;

  @override
  State<MainShell> createState() => _MainShellState();
}

enum _Tab { today, money, papers, house, more }

class _MainShellState extends State<MainShell> {
  var _index = 0;
  final _visited = <_Tab>{_Tab.today};

  @override
  void initState() {
    super.initState();
    final vSettings = widget.settings;
    if (widget.askName && vSettings != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          askWhoAmI(context, vSettings);
        }
      });
    }
  }

  /// Les onglets : Papiers n'existe que lorsque les dossiers de papiers sont là.
  List<_Tab> get _tabs => [
    for (final vTab in _Tab.values)
      if (vTab != _Tab.papers || widget.papers != null) vTab,
  ];

  Widget _build(_Tab pTab) => switch (pTab) {
    _Tab.today => HomeScreen(
      items: widget.items,
      settings: widget.settings,
      papers: widget.papers,
      crashLog: widget.crashLog,
      pcBridge: widget.pcBridge,
      weeklySend: widget.weeklySend,
      showMenu: false,
    ),
    _Tab.money => AnalysisScreen(
      items: widget.items,
      settings: widget.settings,
      papers: widget.papers,
      pcBridge: widget.pcBridge,
    ),
    _Tab.papers => PapersScreen(
      papers: widget.papers!,
      settings: widget.settings,
      items: widget.items,
      pcBridge: widget.pcBridge,
      weeklySend: widget.weeklySend,
    ),
    _Tab.house => HouseScreen(
      items: widget.items,
      settings: widget.settings,
      papers: widget.papers,
    ),
    _Tab.more => MoreScreen(
      items: widget.items,
      settings: widget.settings,
      papers: widget.papers,
      crashLog: widget.crashLog,
      pcBridge: widget.pcBridge,
      weeklySend: widget.weeklySend,
    ),
  };

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vTabs = _tabs;
    final vLabels = {
      _Tab.today: (Icons.today_outlined, Icons.today, vTexts.navToday),
      _Tab.money: (
        Icons.account_balance_wallet_outlined,
        Icons.account_balance_wallet,
        vTexts.navMoney,
      ),
      _Tab.papers: (Icons.folder_copy_outlined, Icons.folder_copy, vTexts.papersTitle),
      _Tab.house: (Icons.house_outlined, Icons.house, vTexts.navHouseShort),
      _Tab.more: (Icons.more_horiz, Icons.more_horiz, vTexts.navMore),
    };

    return Scaffold(
      body: Column(
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: ConsultationMode.listenable,
            builder: (pBuilder, pActive, _) => pActive
                ? Material(
                    key: const Key('consultation-banner'),
                    color: Theme.of(pContext).colorScheme.tertiaryContainer,
                    child: SafeArea(
                      bottom: false,
                      child: ListTile(
                        dense: true,
                        leading: const Icon(Icons.visibility_outlined),
                        title: Text(vTexts.consultationBanner),
                        trailing: TextButton(
                          key: const Key('consultation-exit'),
                          onPressed: () => ConsultationMode.active = false,
                          child: Text(vTexts.consultationExit),
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          Expanded(
            child: IndexedStack(
              index: _index,
              children: [
                for (final vTab in vTabs)
                  _visited.contains(vTab) ? _build(vTab) : const SizedBox.shrink(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        key: const Key('main-tabs'),
        selectedIndex: _index,
        onDestinationSelected: (pIndex) => setState(() {
          _index = pIndex;
          _visited.add(vTabs[pIndex]);
        }),
        destinations: [
          for (final vTab in vTabs)
            NavigationDestination(
              key: Key('tab-${vTab.name}'),
              icon: Icon(vLabels[vTab]!.$1),
              selectedIcon: Icon(vLabels[vTab]!.$2),
              label: vLabels[vTab]!.$3,
            ),
        ],
      ),
    );
  }
}
