import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/agenda.dart';
import '../logic/due.dart';
import '../logic/item.dart';
import '../logic/money.dart';
import '../logic/wheel.dart';
import '../state/items_controller.dart';
import 'backup_screen.dart';
import 'due_text.dart';
import 'family_shape.dart';
import 'item_detail_screen.dart';
import 'item_form_screen.dart';
import 'theme.dart';
import 'wheel_painter.dart';

/// Accueil « à venir » : le cadran des 60 jours, les totaux, puis les échéances par date.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.items});

  final ItemsController items;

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

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return Scaffold(
      appBar: AppBar(
        title: Text(vTexts.appTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.save_alt),
            tooltip: vTexts.backupTitle,
            onPressed: () => Navigator.of(
              pContext,
            ).push(MaterialPageRoute<void>(builder: (_) => BackupScreen(items: items))),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _chooseFamily(pContext),
        icon: const Icon(Icons.add),
        label: Text(vTexts.addItem),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: items,
          builder: (pBuilderContext, _) => _Body(items: items),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.items});

  final ItemsController items;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vColors = JalonColors.of(pContext);
    final vStyles = Theme.of(pContext).textTheme;
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vEvents = items.events;
    final vDots = wheelDots(vEvents, items.now);
    final vRunning = [
      for (final vItem in items.items)
        if (!vItem.stopped) vItem,
    ];
    final vStopped = items.stopped;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Center(
          child: Semantics(
            label: vTexts.wheelLabel,
            child: SizedBox(
              width: 240,
              height: 240,
              child: CustomPaint(
                painter: WheelPainter(colors: vColors, dots: vDots),
                child: Center(
                  child: Text(
                    vTexts.wheelCenterCount(vDots.length),
                    style: vStyles.titleMedium?.copyWith(color: vColors.muted),
                  ),
                ),
              ),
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
        const SizedBox(height: 16),
        if (vEvents.isEmpty && vStopped.isEmpty) ...[
          Text(vTexts.homeEmptyTitle, textAlign: TextAlign.center, style: vStyles.headlineSmall),
          const SizedBox(height: 8),
          Text(
            vTexts.homeEmptyBody,
            textAlign: TextAlign.center,
            style: vStyles.bodyMedium?.copyWith(color: vColors.muted),
          ),
        ],
        for (final vEvent in vEvents) _DueRow(items: items, event: vEvent),
        if (vStopped.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text(vTexts.stoppedSection, style: vStyles.titleSmall?.copyWith(color: vColors.muted)),
          for (final vItem in vStopped) _StoppedRow(items: items, item: vItem),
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

class _DueRow extends StatelessWidget {
  const _DueRow({required this.items, required this.event});

  final ItemsController items;
  final DueEvent event;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vColors = JalonColors.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vItem = event.item;
    final vFamily = familyLabel(vTexts, vItem.family);
    final vSubtitle = switch (event.kind) {
      DueKind.renewal => vTexts.dueRowRenewal(
        vFamily,
        formatMoney(vItem.amountCents ?? 0, pLanguage: vLanguage),
      ),
      DueKind.notice => vTexts.dueRowNotice(vFamily),
      DueKind.maintenance => vTexts.dueRowEvery(vFamily, vItem.everyMonths ?? 0),
      DueKind.expiry => vTexts.dueRowExpiry(vFamily),
    };

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: FamilyMark(family: vItem.family),
      title: Text(vItem.name),
      subtitle: Text(vSubtitle, style: TextStyle(color: vColors.muted)),
      trailing: Text(
        dueLabel(vTexts, daysUntil(event.date, items.now)),
        style: Theme.of(pContext).textTheme.titleMedium,
      ),
      onTap: () => Navigator.of(pContext).push(
        MaterialPageRoute<void>(
          builder: (_) => ItemDetailScreen(items: items, id: vItem.id),
        ),
      ),
    );
  }
}

class _StoppedRow extends StatelessWidget {
  const _StoppedRow({required this.items, required this.item});

  final ItemsController items;
  final JalonItem item;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vColors = JalonColors.of(pContext);

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: FamilyMark(family: item.family),
      title: Text(item.name, style: TextStyle(color: vColors.muted)),
      subtitle: Text(stoppedLabel(vTexts, item.family), style: TextStyle(color: vColors.muted)),
      onTap: () => Navigator.of(pContext).push(
        MaterialPageRoute<void>(
          builder: (_) => ItemDetailScreen(items: items, id: item.id),
        ),
      ),
    );
  }
}
