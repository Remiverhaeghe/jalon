import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/agenda.dart';
import '../logic/crash_log.dart';
import '../logic/due.dart';
import '../logic/fire_and_log.dart';
import '../logic/home_cards.dart';
import '../logic/filter.dart';
import '../logic/levels.dart';
import '../logic/pending.dart' show followUpAfterDays;
import '../logic/money.dart';
import '../logic/papers.dart';
import '../logic/wheel.dart';
import '../state/consultation_mode.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import '../storage/pc_bridge_store.dart';
import '../storage/weekly_send_store.dart';
import 'backup_screen.dart';
import 'calendar_screen.dart';
import 'due_row.dart';
import 'due_text.dart';
import 'family_shape.dart';
import 'guide_home_card.dart';
import 'paper_import.dart';
import 'pc_waiting_card.dart';
import 'help_card.dart';
import 'home_status_bar.dart';
import 'item_form_screen.dart';
import 'late_papers_section.dart';
import 'retention_section.dart';
import 'paper_shelf.dart';
import 'papers_screen.dart';
import 'setup_guide_screen.dart';
import 'pending_section.dart';
import 'profile_picker.dart';
import 'reviews_screen.dart';
import 'search_screen.dart';
import 'budget_alert_card.dart';
import 'month_cap_card.dart';
import 'budget_home_card.dart';
import 'missing_statements_card.dart';
import 'home_cards_sheet.dart';
import 'week_home_card.dart';
import 'rental_home_card.dart';
import 'tax_home_card.dart';
import 'security_sheet.dart';
import 'statements_screen.dart';
import 'theme_sheet.dart';
import 'weekly_send_late_banner.dart';
import 'theme.dart';
import 'wheel_painter.dart';
import 'borne_mark.dart';
import 'home_menu_bar.dart';
import 'incidents_screen.dart';
import 'claims_screen.dart';
import 'meters_screen.dart';
import 'contract_keeper_card.dart';
import 'storage_alert_card.dart';
import '../storage/proof_store.dart';

/// Accueil « à venir » : le cadran des 60 jours, les totaux, puis les échéances par date.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.items,
    this.settings,
    this.papers,
    this.showMenu = true,
    this.crashLog,
    this.pcBridge,
    this.weeklySend,
  });

  final ItemsController items;

  /// Réglages de l'appli ; sans eux, le bouton du thème n'apparaît pas.
  final SettingsController? settings;

  /// Menu de pastilles sous la barre de titre ; coupé quand la barre d'onglets du bas le remplace.
  final bool showMenu;

  /// Dossiers de papiers ; sans eux, le bouton « Papiers » n'apparaît pas.
  final PapersController? papers;

  /// Journal des plantages ; sans lui, le bouton de partage n'apparaît pas.
  final CrashLog? crashLog;

  /// Réglage du dépôt sur le PC, transmis à l'écran de sauvegarde.
  final PcBridgeStore? pcBridge;
  final WeeklySendStore? weeklySend;

  /// Le bouton « Ajouter » demande d'abord ce qu'on veut suivre, puis ouvre le bon formulaire.
  Future<void> _chooseFamily(BuildContext pContext) async {
    final vTexts = AppLocalizations.of(pContext);
    final vNavigator = Navigator.of(pContext);
    final vHints = {
      DueFamily.subscription: vTexts.chooseSubscriptionHint,
      DueFamily.upkeep: vTexts.chooseUpkeepHint,
      DueFamily.warranty: vTexts.chooseWarrantyHint,
    };
    final vFamily = await showModalBottomSheet<DueFamily>(
      context: pContext,
      builder: (pSheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                vTexts.chooseFamilyTitle,
                style: Theme.of(pSheetContext).textTheme.titleMedium,
              ),
            ),
            for (final vFamily in DueFamily.values)
              ListTile(
                leading: FamilyMark(family: vFamily),
                title: Text(familyLabel(vTexts, vFamily)),
                subtitle: Text(vHints[vFamily]!),
                onTap: () => Navigator.of(pSheetContext).pop(vFamily),
              ),
          ],
        ),
      ),
    );
    if (vFamily != null) {
      await vNavigator.push(
        MaterialPageRoute<void>(
          builder: (_) => ItemFormScreen(items: items, family: vFamily),
        ),
      );
    }
  }

  /// Ouvre un écran par-dessus l'accueil.
  void _push(BuildContext pContext, Widget pScreen) =>
      Navigator.of(pContext).push(MaterialPageRoute<void>(builder: (_) => pScreen));

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const BorneMark(size: 28),
            const SizedBox(width: 10),
            Flexible(child: Text(vTexts.appTitle, overflow: TextOverflow.ellipsis)),
          ],
        ),
        actions: [
          ValueListenableBuilder<bool>(
            valueListenable: ConsultationMode.listenable,
            builder: (pBuilderContext, vActive, _) => IconButton(
              key: const Key('home-consultation'),
              icon: Icon(vActive ? Icons.visibility : Icons.visibility_outlined),
              tooltip: vTexts.consultationTitle,
              onPressed: () => ConsultationMode.active = !vActive,
            ),
          ),
          if (settings case final SettingsController vSettings)
            IconButton(
              key: const Key('home-cards-edit'),
              icon: const Icon(Icons.tune),
              tooltip: vTexts.homeCardsEdit,
              onPressed: () => showHomeCardsSheet(pContext, vSettings),
            ),
          IconButton(
            key: const Key('open-calendar'),
            icon: const Icon(Icons.calendar_month_outlined),
            tooltip: vTexts.calendarTitle,
            onPressed: () => _push(pContext, CalendarScreen(items: items)),
          ),
          IconButton(
            key: const Key('open-search'),
            icon: const Icon(Icons.search),
            tooltip: vTexts.globalSearchTitle,
            onPressed: () =>
                _push(pContext, SearchScreen(items: items, papers: papers, settings: settings)),
          ),
        ],
        bottom: !showMenu
            ? null
            : HomeMenuBar(
                entries: [
                  HomeMenuEntry(
                    key: const Key('open-reviews'),
                    icon: Icons.insights_outlined,
                    label: vTexts.reviewsOpen,
                    onTap: () => _push(
                      pContext,
                      ReviewsScreen(items: items, settings: settings, papers: papers),
                    ),
                  ),
                  if (papers case final PapersController vPapers)
                    HomeMenuEntry(
                      key: const Key('open-papers'),
                      icon: Icons.folder_copy_outlined,
                      label: vTexts.papersTitle,
                      onTap: () => _push(
                        pContext,
                        PapersScreen(
                          papers: vPapers,
                          settings: settings,
                          items: items,
                          pcBridge: pcBridge,
                          weeklySend: weeklySend,
                        ),
                      ),
                    ),
                  HomeMenuEntry(
                    key: const Key('open-statements'),
                    icon: Icons.account_balance_outlined,
                    label: vTexts.statementsTitle,
                    onTap: () => _push(
                      pContext,
                      StatementsScreen(
                        items: items,
                        settings: settings,
                        papers: papers,
                        collapseDetail: true,
                        pcBridge: pcBridge,
                      ),
                    ),
                  ),
                  HomeMenuEntry(
                    key: const Key('open-calendar'),
                    icon: Icons.calendar_month,
                    label: vTexts.calendarTitle,
                    onTap: () => _push(pContext, CalendarScreen(items: items)),
                  ),
                  HomeMenuEntry(
                    key: const Key('open-backup'),
                    icon: Icons.save_alt,
                    label: vTexts.backupTitle,
                    onTap: () => _push(
                      pContext,
                      BackupScreen(
                        items: items,
                        papers: papers,
                        settings: settings,
                        crashLog: crashLog,
                        pcBridge: pcBridge,
                        weeklySend: weeklySend,
                      ),
                    ),
                  ),
                  if (settings case final SettingsController vSettings) ...[
                    HomeMenuEntry(
                      key: const Key('open-theme'),
                      icon: Icons.brightness_6_outlined,
                      label: vTexts.themeTitle,
                      onTap: () => showThemeSheet(pContext, vSettings),
                    ),
                    HomeMenuEntry(
                      key: const Key('open-lock'),
                      icon: Icons.lock_outline,
                      label: vTexts.menuLock,
                      onTap: () => showSecuritySheet(pContext, vSettings),
                    ),
                    HomeMenuEntry(
                      key: const Key('open-incidents'),
                      icon: Icons.report_problem_outlined,
                      label: vTexts.incidentsOpen,
                      onTap: () => _push(
                        pContext,
                        IncidentsScreen(settings: vSettings, proofs: items.proofs),
                      ),
                    ),
                    HomeMenuEntry(
                      key: const Key('open-claims'),
                      icon: Icons.health_and_safety_outlined,
                      label: vTexts.claimsOpen,
                      onTap: () => _push(pContext, ClaimsScreen(settings: vSettings)),
                    ),
                    HomeMenuEntry(
                      key: const Key('open-meters'),
                      icon: Icons.speed_outlined,
                      label: vTexts.metersOpen,
                      onTap: () => _push(
                        pContext,
                        MetersScreen(
                          settings: vSettings,
                          readPhoto: switch (items.proofs) {
                            final ProofStore vProofs => () => vProofs.readPhoto(ProofSource.camera),
                            null => null,
                          },
                        ),
                      ),
                    ),
                  ],
                ],
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _chooseFamily(pContext),
        icon: const Icon(Icons.add),
        label: Text(vTexts.addItem),
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (weeklySend case final WeeklySendStore vWeekly)
              WeeklySendLateBanner(store: vWeekly, now: () => items.now),
            if (settings case final SettingsController vSettings)
              ProfilePicker(settings: vSettings, items: items, papers: papers),
            Expanded(
              child: ListenableBuilder(
                listenable: items,
                builder: (pBuilderContext, _) => _Body(
                  items: items,
                  papers: papers,
                  settings: settings,
                  weeklySend: weeklySend,
                  pcBridge: pcBridge,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Au moins ce nombre d'éléments pour que la recherche et les filtres apparaissent.
const _filterThreshold = 3;

class _Body extends StatefulWidget {
  const _Body({required this.items, this.papers, this.settings, this.weeklySend, this.pcBridge});

  final ItemsController items;
  final PapersController? papers;
  final SettingsController? settings;
  final WeeklySendStore? weeklySend;
  final PcBridgeStore? pcBridge;

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  DueFamily? _family;
  var _query = '';

  ItemsController get items => widget.items;

  /// Recherche par nom ou note, puis choix de la famille.
  List<Widget> _filters(AppLocalizations pTexts) {
    final vLabels = {
      null: pTexts.filterAll,
      DueFamily.subscription: pTexts.filterSubscriptions,
      DueFamily.upkeep: pTexts.filterUpkeep,
      DueFamily.warranty: pTexts.filterWarranties,
    };

    return [
      TextField(
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: pTexts.searchHint,
        ),
        onChanged: (pValue) => setState(() => _query = pValue),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        children: [
          for (final vEntry in vLabels.entries)
            ChoiceChip(
              label: Text(vEntry.value),
              selected: _family == vEntry.key,
              onSelected: (_) => setState(() => _family = vEntry.key),
            ),
        ],
      ),
      const SizedBox(height: 8),
    ];
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vColors = JalonColors.of(pContext);
    final vStyles = Theme.of(pContext).textTheme;
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vAllEvents = items.events;
    final vDots = wheelDots(vAllEvents, items.now);
    final vFiltering = _family != null || _query.trim().isNotEmpty;
    final vEvents = prioritizedEvents(
      filterEvents(vAllEvents, pFamily: _family, pQuery: _query),
      items.now,
    );
    final vRunning = [
      for (final vItem in items.items)
        if (!vItem.stopped) vItem,
    ];
    final vStopped = filterItems(items.stopped, pFamily: _family, pQuery: _query);
    // L'échéance la plus pressante a sa propre carte en haut : elle ne se répète pas dans la liste
    final vNext = !vFiltering && vEvents.isNotEmpty ? vEvents.first : null;
    final vListed = vNext == null ? vEvents : vEvents.skip(1).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Card(
          key: const Key('home-next'),
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Semantics(
                  label: vTexts.wheelLabel,
                  child: SizedBox(
                    width: 112,
                    height: 112,
                    child: CustomPaint(
                      painter: WheelPainter(colors: vColors, dots: vDots, strokeWidth: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: Center(
                          child: Text(
                            vTexts.wheelCenterCount(vDots.length),
                            textAlign: TextAlign.center,
                            style: vStyles.bodySmall?.copyWith(color: vColors.muted),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: vNext == null
                      ? const SizedBox.shrink()
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              vTexts.homeNextTitle,
                              style: vStyles.labelLarge?.copyWith(color: vColors.muted),
                            ),
                            DueRow(items: items, event: vNext, compact: true),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const _Legend(),
        if (yearlyCents(vRunning, pNow: items.now) > 0) ...[
          const SizedBox(height: 16),
          Text(
            vTexts.totalPerMonth(
              formatMoney(monthlyCents(vRunning, pNow: items.now), pLanguage: vLanguage),
            ),
            textAlign: TextAlign.center,
            style: vStyles.titleLarge,
          ),
          Text(
            vTexts.totalPerYear(
              formatMoney(yearlyCents(vRunning, pNow: items.now), pLanguage: vLanguage),
            ),
            textAlign: TextAlign.center,
            style: vStyles.bodyMedium?.copyWith(color: vColors.muted),
          ),
          Text(
            vTexts.totalTenYears(
              formatMoney(
                overHorizonCents(yearlyCents(vRunning, pNow: items.now)),
                pLanguage: vLanguage,
              ),
            ),
            textAlign: TextAlign.center,
            style: vStyles.bodyMedium?.copyWith(color: vColors.muted),
          ),
        ],
        if (savedYearlyCents(items.items) > 0) ...[
          const SizedBox(height: 4),
          Text(
            vTexts.totalSaved(
              formatMoney(savedYearlyCents(items.items), pLanguage: vLanguage),
              formatMoney(overHorizonCents(savedYearlyCents(items.items)), pLanguage: vLanguage),
            ),
            textAlign: TextAlign.center,
            style: vStyles.bodyMedium?.copyWith(color: vColors.upkeep),
          ),
        ],
        if (upkeepYearlyCents(vRunning) > 0) ...[
          const SizedBox(height: 4),
          Text(
            vTexts.totalUpkeepPerYear(
              formatMoney(upkeepYearlyCents(vRunning), pLanguage: vLanguage),
            ),
            textAlign: TextAlign.center,
            style: vStyles.bodyMedium?.copyWith(color: vColors.muted),
          ),
        ],
        ListenableBuilder(
          listenable: Listenable.merge([items, ?widget.settings, ?widget.papers]),
          builder: (pContext, _) => HomeStatusBar(
            items: items,
            settings: widget.settings,
            papers: widget.papers,
            weeklySend: widget.weeklySend,
          ),
        ),
        if (widget.settings case final SettingsController vSettings)
          HelpCard(
            settings: vSettings,
            guide: widget.papers == null
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SetupGuideScreen(
                        settings: vSettings,
                        papers: widget.papers!,
                        items: items,
                      ),
                    ),
                  ),
          ),
        if (widget.papers case final PapersController vStoragePapers)
          StorageAlertCard(papers: vStoragePapers),
        if (widget.pcBridge case final PcBridgeStore vBridge)
          if (widget.papers case final PapersController vPapers)
            PcWaitingCard(
              pcBridge: vBridge,
              onFile: () => fireAndLog(
                'rangement des fichiers du PC',
                importPaper(
                  context,
                  vPapers,
                  settings: widget.settings,
                  items: items,
                  pcBridge: vBridge,
                  fromPcDirectly: true,
                ),
              ),
            ),
        if (widget.settings case final SettingsController vSettings)
          if (widget.papers case final PapersController vPapers)
            GuideHomeCard(
              settings: vSettings,
              papers: vPapers,
              now: items.now,
              onOpen: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      SetupGuideScreen(settings: vSettings, papers: vPapers, items: items),
                ),
              ),
            ),
        if (widget.settings case final SettingsController vSettings)
          ListenableBuilder(
            listenable: vSettings,
            builder: (pContext, _) => Column(
              children: [
                MonthCapCard(settings: vSettings, now: widget.items.now),
                BudgetAlertCard(settings: vSettings),
                for (final vCard in vSettings.homeCards)
                  if (!vSettings.hiddenHomeCards.contains(vCard))
                    switch (vCard) {
                      HomeCard.tax => TaxHomeCard(items: items, settings: vSettings),
                      HomeCard.week => WeekHomeCard(items: items),
                      HomeCard.rental => RentalHomeCard(items: items, settings: vSettings),
                      HomeCard.budget => BudgetHomeCard(items: items, settings: vSettings),
                    },
              ],
            ),
          )
        else ...[
          WeekHomeCard(items: items),
          BudgetHomeCard(items: items, settings: null),
        ],
        if (widget.papers case final PapersController vPapers) ...[
          const SizedBox(height: 8),
          MissingStatementsCard(papers: vPapers, items: items),
          PendingSection(
            papers: vPapers,
            followUpDays: widget.settings?.followUpDays ?? followUpAfterDays,
            view: items.view,
          ),
          LatePapersSection(papers: vPapers, view: items.view),
          ListenableBuilder(
            listenable: vPapers,
            builder: (pBuilder, _) => RetentionSection(
              papers: vPapers,
              folderIds: {
                for (final vFolder in vPapers.folders)
                  if (items.view.shows(vFolder.ownerId)) vFolder.id,
              },
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (vAllEvents.isEmpty && items.stopped.isEmpty)
          EmptyNote(title: vTexts.homeEmptyTitle, text: vTexts.homeEmptyBody),
        if (items.items.length >= _filterThreshold) ..._filters(vTexts),
        if (_family == DueFamily.subscription && widget.papers != null && widget.settings != null)
          ContractKeeperCard(items: items, papers: widget.papers!, settings: widget.settings!),
        if (_family == DueFamily.subscription && widget.papers != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: PaperShelf(
              key: const Key('subscription-contracts'),
              papers: widget.papers!,
              view: items.view,
              kinds: const {PaperKind.subscriptionContract},
            ),
          ),
        if (vFiltering && vEvents.isEmpty && vStopped.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              vTexts.noResults,
              textAlign: TextAlign.center,
              style: vStyles.bodyMedium?.copyWith(color: vColors.muted),
            ),
          ),
        if (vFiltering)
          for (final vEvent in vEvents) DueRow(items: items, event: vEvent)
        else
          for (final vEntry in groupByLevel(vListed, items.now).entries) ...[
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Text(
                switch (vEntry.key) {
                  DueLevel.urgent => vTexts.dueLevelUrgent,
                  DueLevel.week => vTexts.dueLevelWeek,
                  DueLevel.later => vTexts.dueLevelLater,
                },
                key: Key('level-${vEntry.key.name}'),
                style: vStyles.titleSmall?.copyWith(color: vColors.muted),
              ),
            ),
            for (final vEvent in vEntry.value) DueRow(items: items, event: vEvent),
          ],
        if (vStopped.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text(vTexts.stoppedSection, style: vStyles.titleSmall?.copyWith(color: vColors.muted)),
          for (final vItem in vStopped) StoppedRow(items: items, item: vItem),
        ],
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 16,
      runSpacing: 4,
      children: [
        for (final vFamily in DueFamily.values)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FamilyMark(family: vFamily, size: 20),
              const SizedBox(width: 6),
              Text(familyLabel(vTexts, vFamily)),
            ],
          ),
      ],
    );
  }
}
