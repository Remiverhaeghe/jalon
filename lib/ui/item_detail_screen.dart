import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/agenda.dart';
import '../logic/due.dart';
import '../logic/end_of_life.dart';
import '../logic/invoice_apply.dart';
import '../logic/invoice_reader.dart';
import '../logic/item.dart';
import '../logic/money.dart';
import '../logic/promo.dart';
import '../state/items_controller.dart';
import '../storage/file_sharer.dart';
import '../storage/proof_store.dart';
import 'due_text.dart';
import 'family_shape.dart';
import 'item_action_bar.dart';
import 'item_changes_section.dart';
import 'item_header.dart';
import 'item_form_screen.dart';
import 'promo_dialog.dart';
import 'proof_viewer.dart';
import 'termination_screen.dart';
import 'theme.dart';

/// Fiche d'un élément : ses données, et de quoi le modifier, l'arrêter ou le supprimer.
class ItemDetailScreen extends StatelessWidget {
  const ItemDetailScreen({
    super.key,
    required this.items,
    required this.id,
    this.sharer = const SystemFileSharer(),
  });

  /// Envoie le PDF joint vers une appli qui sait l'ouvrir.
  final FileSharer sharer;

  final ItemsController items;
  final String id;

  Future<void> _confirmDelete(BuildContext pContext, JalonItem pItem) async {
    final vTexts = AppLocalizations.of(pContext);
    final vNavigator = Navigator.of(pContext);
    final vSure = await showDialog<bool>(
      context: pContext,
      builder: (pDialogContext) => AlertDialog(
        title: Text(vTexts.deleteConfirmTitle),
        content: Text(vTexts.deleteConfirmBody(pItem.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(pDialogContext).pop(false),
            child: Text(vTexts.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(pDialogContext).pop(true),
            child: Text(vTexts.deleteItem),
          ),
        ],
      ),
    );
    if (vSure ?? false) {
      await items.remove(pItem.id);
      vNavigator.pop();
    }
  }

  /// Dernier changement de prix : l'écart d'un paiement et ce qu'il pèse sur l'année.
  List<Widget> _priceFacts(
    AppLocalizations pTexts,
    DateFormat pDate,
    String pLanguage,
    JalonItem pItem,
  ) {
    final vLast = pItem.priceChanges.last;
    final vPerYear = vLast.deltaCents * (12 ~/ (pItem.period?.months ?? 12));
    String signed(int pCents) =>
        '${pCents > 0 ? '+' : ''}${formatMoney(pCents, pLanguage: pLanguage)}';

    return [
      _Fact(
        label: pTexts.factPriceChange,
        value: pTexts.priceChangeValue(
          pDate.format(vLast.date),
          signed(vLast.deltaCents),
          signed(vPerYear),
        ),
      ),
    ];
  }

  /// Faits de la fiche, selon la famille.
  List<Widget> _facts(
    AppLocalizations pTexts,
    DateFormat pDate,
    String pLanguage,
    JalonItem pItem,
  ) {
    final vNow = items.now;
    final vActive = !pItem.stopped;

    return switch (pItem.family) {
      DueFamily.subscription => [
        if (subscriptionYearlyCents(pItem) > 0) ...[
          for (final (vLabel, vCents) in [
            (
              vActive ? pTexts.factMonthly : pTexts.savedPerMonth,
              perMonthCents(subscriptionYearlyCents(pItem)),
            ),
            (vActive ? pTexts.factYearly : pTexts.savedPerYear, subscriptionYearlyCents(pItem)),
            (
              vActive ? pTexts.factTenYears : pTexts.savedTenYears,
              overHorizonCents(subscriptionYearlyCents(pItem)),
            ),
          ])
            _Fact(
              label: vLabel,
              value: formatMoney(vCents, pLanguage: pLanguage),
            ),
        ],
        if (pItem.priceChanges.isNotEmpty) ..._priceFacts(pTexts, pDate, pLanguage, pItem),
        if (hasPromo(pItem))
          _Fact(
            label: pTexts.factPromo,
            value: pTexts.promoValue(
              pDate.format(pItem.promoUntil!),
              formatMoney(pItem.promoNextCents!, pLanguage: pLanguage),
            ),
          ),
        if (nextRenewal(pItem, vNow) case final DateTime vNext when vActive) ...[
          _Fact(label: pTexts.factRenewal, value: pDate.format(vNext)),
          if (pItem.noticeDays case final int vDays)
            _Fact(
              label: pTexts.factNotice,
              value: pDate.format(DateTime(vNext.year, vNext.month, vNext.day - vDays)),
            ),
        ],
      ],
      DueFamily.upkeep => [
        if (pItem.everyMonths != null || pItem.everyKm != null)
          _Fact(
            label: pTexts.factEvery,
            value: [
              if (pItem.everyMonths != null) pTexts.everyMonthsValue(pItem.everyMonths!),
              if (pItem.everyKm != null) pTexts.everyKmValue(_km(pItem.everyKm!, pLanguage)),
            ].join(' · '),
          ),
        if (pItem.lastDone != null)
          _Fact(label: pTexts.factLastDone, value: pDate.format(pItem.lastDone!)),
        if (nextMaintenance(pItem) case final DateTime vNext when vActive)
          _Fact(label: pTexts.factNextDone, value: pDate.format(vNext)),
        if (pItem.lastKm != null && pItem.everyKm != null)
          _Fact(
            label: pTexts.factNextKm,
            value: pTexts.everyKmValue(_km(pItem.lastKm! + pItem.everyKm!, pLanguage)),
          ),
      ],
      DueFamily.warranty => [
        if (pItem.purchased != null)
          _Fact(label: pTexts.factPurchased, value: pDate.format(pItem.purchased!)),
        if (warrantyEnd(pItem) case final DateTime vEnd)
          _Fact(label: pTexts.factWarrantyEnd, value: pDate.format(vEnd)),
        if (endOfLife(pItem) case final DateTime vLife)
          _Fact(
            label: pTexts.factLifeEnd,
            value: switch (lifeStage(pItem, items.now)) {
              LifeStage.over => pTexts.lifeOver(pDate.format(vLife)),
              LifeStage.soon => pTexts.lifeSoon(pDate.format(vLife)),
              _ => pDate.format(vLife),
            },
          ),
        if (pItem.amountCents != null)
          _Fact(
            label: pTexts.fieldPrice,
            value: formatMoney(pItem.amountCents!, pLanguage: pLanguage),
          ),
      ],
    };
  }

  static String _km(int pKm, String pLanguage) =>
      NumberFormat.decimalPattern(pLanguage).format(pKm);

  /// Passages faits, le plus récent d'abord : date, coût et kilométrage quand ils sont notés.
  List<Widget> _history(
    AppLocalizations pTexts,
    DateFormat pDate,
    String pLanguage,
    JalonItem pItem,
  ) => [
    const SizedBox(height: 16),
    Text(pTexts.factHistory, style: const TextStyle(fontWeight: FontWeight.w600)),
    for (final vEntry in pItem.history.reversed)
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(
          [
            pDate.format(vEntry.date),
            if (vEntry.costCents != null) formatMoney(vEntry.costCents!, pLanguage: pLanguage),
            if (vEntry.km != null) pTexts.everyKmValue(_km(vEntry.km!, pLanguage)),
          ].join(' · '),
        ),
      ),
  ];

  /// Suspend les paiements jusqu'à un jour choisi : ils ne comptent plus d'ici là.
  Future<void> _pause(BuildContext pContext, JalonItem pItem) async {
    final vTexts = AppLocalizations.of(pContext);
    final vNow = items.now;
    final vTomorrow = DateTime(vNow.year, vNow.month, vNow.day + 1);
    final vPicked = await showDatePicker(
      context: pContext,
      helpText: vTexts.pauseHelp,
      initialDate: DateTime(vNow.year, vNow.month + 1, vNow.day),
      firstDate: vTomorrow,
      lastDate: DateTime(vNow.year + 3),
    );
    if (vPicked != null) {
      await items.save(pItem.copyWith(pausedUntil: vPicked));
    }
  }

  /// Reporte les rappels de l'élément : demain, dans trois jours, dans une semaine, ou les
  /// rétablit. L'échéance ne bouge pas.
  Future<void> _snooze(BuildContext pContext, JalonItem pItem) async {
    final vTexts = AppLocalizations.of(pContext);
    final vDays = await showModalBottomSheet<int>(
      context: pContext,
      builder: (pSheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final vOption in const [1, 3, 7])
              ListTile(
                key: Key('snooze-$vOption'),
                leading: const Icon(Icons.snooze),
                title: Text(vTexts.snoozeOption(vOption)),
                onTap: () => Navigator.pop(pSheet, vOption),
              ),
            if (pItem.isSnoozed(items.now))
              ListTile(
                key: const Key('snooze-clear'),
                leading: const Icon(Icons.notifications_active_outlined),
                title: Text(vTexts.snoozeClear),
                onTap: () => Navigator.pop(pSheet, 0),
              ),
          ],
        ),
      ),
    );
    if (vDays == null) {
      return;
    }
    final vNow = items.now;
    await items.save(
      vDays == 0
          ? pItem.copyWith(clearSnooze: true)
          : pItem.copyWith(snoozedUntil: DateTime(vNow.year, vNow.month, vNow.day + vDays)),
    );
  }

  /// Note un passage fait aujourd'hui, avec son coût et son kilométrage s'ils sont connus.
  Future<void> _markDone(BuildContext pContext, JalonItem pItem) async {
    final vEntry = await showDialog<DoneEntry>(
      context: pContext,
      builder: (_) => _DoneDialog(today: items.now),
    );
    if (vEntry != null) {
      await items.save(pItem.copyWith(history: [...pItem.history, vEntry]));
    }
  }

  /// Choisit la source de la photo (appareil photo ou galerie), puis la joint à l'élément.
  Future<void> _addProof(BuildContext pContext, JalonItem pItem) async {
    final vTexts = AppLocalizations.of(pContext);
    final vSource = await showModalBottomSheet<ProofSource>(
      context: pContext,
      builder: (pSheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(vTexts.proofCamera),
              onTap: () => Navigator.of(pSheetContext).pop(ProofSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(vTexts.proofGallery),
              onTap: () => Navigator.of(pSheetContext).pop(ProofSource.gallery),
            ),
            if (defaultTargetPlatform == TargetPlatform.android)
              ListTile(
                key: const Key('proof-scan'),
                leading: const Icon(Icons.document_scanner_outlined),
                title: Text(vTexts.proofScan),
                onTap: () => Navigator.of(pSheetContext).pop(ProofSource.scan),
              ),
            ListTile(
              key: const Key('proof-pdf'),
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: Text(vTexts.proofPdf),
              onTap: () => Navigator.of(pSheetContext).pop(ProofSource.pdf),
            ),
          ],
        ),
      ),
    );
    if (vSource != null) {
      await items.attachProof(pItem, vSource);
    }
  }

  /// Lit la facture sur le téléphone, montre ce qui a été compris, puis l'applique si l'utilisateur
  /// l'accepte.
  Future<void> _readInvoice(BuildContext pContext, ProofStore pStore, JalonItem pItem) async {
    final vTexts = AppLocalizations.of(pContext);
    final vMessenger = ScaffoldMessenger.of(pContext);
    final vName = pItem.proof;
    final vText = vName == null ? null : await pStore.readText(vName);
    final vGuess = vText == null ? null : readInvoice(vText, items.now);
    if (vGuess == null || vGuess.isEmpty) {
      vMessenger.showSnackBar(SnackBar(content: Text(vTexts.invoiceNothing)));

      return;
    }
    if (!pContext.mounted) {
      return;
    }
    final vApply = await showDialog<bool>(
      context: pContext,
      builder: (_) => _InvoiceDialog(guess: vGuess, family: pItem.family),
    );
    if (vApply ?? false) {
      await items.save(applyInvoice(pItem, vGuess));
    }
  }

  /// Envoie le PDF déchiffré vers l'appli que l'utilisateur choisit dans la feuille de partage.
  Future<void> _openPdf(BuildContext pContext, ProofStore pStore, String pName) async {
    final vTexts = AppLocalizations.of(pContext);
    final vMessenger = ScaffoldMessenger.of(pContext);
    final vBytes = await pStore.read(pName);
    if (vBytes == null) {
      vMessenger.showSnackBar(SnackBar(content: Text(vTexts.proofMissing)));

      return;
    }
    await sharer.shareBytes(pName, vBytes, pMime: 'application/pdf');
  }

  /// Photo de la facture ou de la notice : miniature qui s'ouvre en grand, ou de quoi en ajouter une.
  List<Widget> _proof(BuildContext pContext, AppLocalizations pTexts, JalonItem pItem) {
    final vStore = items.proofs;
    if (vStore == null) {
      return const [];
    }
    final vName = pItem.proof;
    final vPdf = vName != null && isPdfProof(vName);
    final vImage = vName == null || vPdf ? null : vStore.image(vName);

    return [
      const SizedBox(height: 16),
      Text(pTexts.factProof, style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      if (vImage != null)
        InkWell(
          onTap: () => Navigator.of(
            pContext,
          ).push(MaterialPageRoute<void>(builder: (_) => ProofViewer(image: vImage))),
          child: Semantics(
            label: pTexts.proofOpen,
            image: true,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image(
                image: ResizeImage(vImage, width: 800),
                height: 160,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
      if (vPdf)
        ListTile(
          key: const Key('proof-pdf-open'),
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.picture_as_pdf_outlined),
          title: Text(pTexts.proofPdfAttached),
          trailing: TextButton(
            onPressed: () => _openPdf(pContext, vStore, vName),
            child: Text(pTexts.proofPdfOpen),
          ),
        ),
      if (vName != null && !vPdf && vImage == null) Text(pTexts.proofMissing),
      Wrap(
        spacing: 8,
        children: [
          TextButton(
            onPressed: () => _addProof(pContext, pItem),
            child: Text(vName == null ? pTexts.proofAdd : pTexts.proofReplace),
          ),
          if (vName != null && !vPdf && vImage != null)
            TextButton(
              key: const Key('invoice-read'),
              onPressed: () => _readInvoice(pContext, vStore, pItem),
              child: Text(pTexts.invoiceRead),
            ),
          if (vName != null)
            TextButton(onPressed: () => items.detachProof(pItem), child: Text(pTexts.proofRemove)),
        ],
      ),
    ];
  }

  /// Note un paiement fait aujourd'hui, au montant de l'abonnement.
  Future<void> _markPaid(JalonItem pItem) {
    final vNow = items.now;
    final vEntry = DoneEntry(
      date: DateTime(vNow.year, vNow.month, vNow.day),
      costCents: pItem.amountCents,
    );

    return items.save(pItem.copyWith(history: [...pItem.history, vEntry]));
  }

  /// Note un nouveau prix : l'ancien reste dans la liste des changements, pour mesurer l'écart.
  Future<void> _changePrice(BuildContext pContext, JalonItem pItem) async {
    final vCents = await showDialog<int>(
      context: pContext,
      builder: (_) => _PriceDialog(initial: pItem.amountCents),
    );
    final vOld = pItem.amountCents;
    if (vCents == null || vOld == null || vCents == vOld) {
      return;
    }
    final vNow = items.now;
    await items.save(
      pItem.copyWith(
        amountCents: vCents,
        priceChanges: [
          ...pItem.priceChanges,
          PriceChange(
            date: DateTime(vNow.year, vNow.month, vNow.day),
            fromCents: vOld,
            toCents: vCents,
          ),
        ],
      ),
    );
  }

  /// Note que le tarif est une promotion : à sa fin, le prix d'après s'applique tout seul.
  Future<void> _setPromo(BuildContext pContext, JalonItem pItem) async {
    final vChoice = await askPromo(pContext);
    if (vChoice == null) {
      return;
    }
    final vNow = items.now;
    final vUntil = addMonths(DateTime(vNow.year, vNow.month, vNow.day), vChoice.months);
    await items.save(pItem.copyWith(promoUntil: vUntil, promoNextCents: vChoice.nextCents));
  }

  /// Relève le compteur : le kilométrage actuel sert à savoir s'il reste moins de 1 000 km.
  Future<void> _readOdometer(BuildContext pContext, JalonItem pItem) async {
    final vKm = await showDialog<int>(
      context: pContext,
      builder: (_) => _OdometerDialog(initial: currentKm(pItem)),
    );
    if (vKm != null) {
      final vNow = items.now;
      await items.save(
        pItem.copyWith(odometerKm: vKm, odometerOn: DateTime(vNow.year, vNow.month, vNow.day)),
      );
    }
  }

  /// Les actions voisines de la fiche, en icônes : chacune garde son nom en infobulle.
  List<ItemAction> _actions(BuildContext pContext, AppLocalizations pTexts, JalonItem pItem) {
    final vSubscription = pItem.family == DueFamily.subscription && !pItem.stopped;
    final vPaused = pItem.isPaused(items.now);

    return [
      if (pItem.family == DueFamily.upkeep && !pItem.stopped && pItem.everyKm != null)
        ItemAction(
          key: const Key('detail-odometer'),
          icon: Icons.speed_outlined,
          tooltip: pTexts.odometerButton,
          onTap: () => _readOdometer(pContext, pItem),
        ),
      if (vSubscription && pItem.amountCents != null) ...[
        ItemAction(
          key: const Key('detail-price'),
          icon: Icons.price_change_outlined,
          tooltip: pTexts.priceChangeButton,
          onTap: () => _changePrice(pContext, pItem),
        ),
        ItemAction(
          key: const Key('detail-promo'),
          icon: Icons.local_offer_outlined,
          tooltip: hasPromo(pItem) ? pTexts.promoClear : pTexts.promoButton,
          onTap: () => hasPromo(pItem)
              ? items.save(pItem.copyWith(clearPromo: true))
              : _setPromo(pContext, pItem),
        ),
      ],
      if (vSubscription)
        ItemAction(
          key: const Key('detail-pause'),
          icon: vPaused ? Icons.play_circle_outline : Icons.pause_circle_outline,
          tooltip: vPaused ? pTexts.resumePayments : pTexts.pauseItem,
          onTap: () =>
              vPaused ? items.save(pItem.copyWith(clearPause: true)) : _pause(pContext, pItem),
        ),
      if (!pItem.stopped)
        ItemAction(
          key: const Key('snooze-button'),
          icon: Icons.snooze_outlined,
          tooltip: pTexts.snoozeButton,
          onTap: () => _snooze(pContext, pItem),
        ),
      ItemAction(
        key: const Key('detail-edit'),
        icon: Icons.edit_outlined,
        tooltip: pTexts.editItem,
        onTap: () => Navigator.of(pContext).push(
          MaterialPageRoute<void>(
            builder: (_) => ItemFormScreen(items: items, family: pItem.family, existing: pItem),
          ),
        ),
      ),
      if (vSubscription)
        ItemAction(
          key: const Key('open-termination'),
          icon: Icons.exit_to_app_outlined,
          tooltip: pTexts.terminationOpen,
          onTap: () => Navigator.of(pContext).push(
            MaterialPageRoute<void>(
              builder: (_) => TerminationScreen(
                service: pItem.name,
                today: items.now,
                effective: nextRenewal(pItem, items.now),
              ),
            ),
          ),
        ),
      ItemAction(
        key: const Key('detail-stop'),
        icon: pItem.stopped ? Icons.restart_alt : Icons.stop_circle_outlined,
        tooltip: pItem.stopped ? pTexts.resumeItem : stopActionLabel(pTexts, pItem.family),
        onTap: () => items.setStopped(pItem, pStopped: !pItem.stopped),
      ),
      ItemAction(
        key: const Key('detail-delete'),
        icon: Icons.delete_outline,
        tooltip: pTexts.deleteItem,
        danger: true,
        onTap: () => _confirmDelete(pContext, pItem),
      ),
    ];
  }

  @override
  Widget build(BuildContext pContext) {
    return ListenableBuilder(
      listenable: items,
      builder: (pBuilderContext, _) {
        final vItem = items.byId(id);
        if (vItem == null) {
          return const Scaffold();
        }

        return _content(pBuilderContext, vItem);
      },
    );
  }

  Widget _content(BuildContext pContext, JalonItem pItem) {
    final vTexts = AppLocalizations.of(pContext);
    final vColors = JalonColors.of(pContext);
    final vLocale = Localizations.localeOf(pContext);
    final vLanguage = vLocale.languageCode;
    final vDate = DateFormat.yMMMMd(vLocale.toString());
    return Scaffold(
      appBar: AppBar(title: Text(pItem.name)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (pItem.family == DueFamily.subscription)
              SubscriptionHeader(item: pItem, now: items.now)
            else
              Row(
                children: [
                  FamilyMark(family: pItem.family),
                  const SizedBox(width: 8),
                  Text(familyLabel(vTexts, pItem.family)),
                  if (pItem.stopped) ...[
                    const SizedBox(width: 12),
                    Text(
                      stoppedLabel(vTexts, pItem.family),
                      style: TextStyle(color: vColors.muted),
                    ),
                  ],
                ],
              ),
            const SizedBox(height: 16),
            if (pItem.isPaused(items.now))
              _Fact(
                label: vTexts.factPaused,
                value: vTexts.pausedUntilValue(vDate.format(pItem.pausedUntil!)),
              ),
            ..._facts(vTexts, vDate, vLanguage, pItem),
            if (pItem.isSnoozed(items.now))
              _Fact(
                key: const Key('fact-snoozed'),
                label: vTexts.factSnoozed,
                value: vTexts.snoozedUntilValue(vDate.format(pItem.snoozedUntil!)),
              ),
            _Fact(
              label: vTexts.factReminders,
              value: vTexts.remindersBefore(
                pItem.remindDays.map((pDays) => vTexts.daysShort(pDays)).join(', '),
              ),
            ),
            if (pItem.group.isNotEmpty) _Fact(label: vTexts.fieldGroup, value: pItem.group),
            if (pItem.reference.isNotEmpty)
              _Fact(label: vTexts.fieldReference, value: pItem.reference),
            if (pItem.contact.isNotEmpty) _Fact(label: vTexts.fieldContact, value: pItem.contact),
            if (pItem.note.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(pItem.note, style: TextStyle(color: vColors.muted)),
            ],
            if (pItem.history.isNotEmpty) ..._history(vTexts, vDate, vLanguage, pItem),
            ..._proof(pContext, vTexts, pItem),
            ItemChangesSection(item: pItem),
            const SizedBox(height: 24),
            if (pItem.family == DueFamily.upkeep && !pItem.stopped) ...[
              FilledButton(
                onPressed: () => _markDone(pContext, pItem),
                child: Text(vTexts.markDone),
              ),
              const SizedBox(height: 16),
            ],
            if (pItem.family == DueFamily.subscription &&
                !pItem.stopped &&
                pItem.amountCents != null) ...[
              FilledButton(onPressed: () => _markPaid(pItem), child: Text(vTexts.markPaid)),
              const SizedBox(height: 16),
            ],
            ItemActionBar(actions: _actions(pContext, vTexts, pItem)),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext pContext) {
    final vColors = JalonColors.of(pContext);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: TextStyle(color: vColors.muted)),
          ),
          Flexible(child: Text(value, textAlign: TextAlign.end)),
        ],
      ),
    );
  }
}

/// Fenêtre « Passage fait » : coût et kilométrage facultatifs. Elle garde ses propres champs, pour
/// qu'ils ne soient libérés qu'une fois la fenêtre refermée.
class _DoneDialog extends StatefulWidget {
  const _DoneDialog({required this.today});

  final DateTime today;

  @override
  State<_DoneDialog> createState() => _DoneDialogState();
}

class _DoneDialogState extends State<_DoneDialog> {
  final _cost = TextEditingController();
  final _km = TextEditingController();

  @override
  void dispose() {
    _cost.dispose();
    _km.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.doneTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _cost,
            decoration: InputDecoration(labelText: vTexts.doneCost),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          TextField(
            controller: _km,
            decoration: InputDecoration(labelText: vTexts.doneKm),
            keyboardType: TextInputType.number,
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(
          onPressed: () => Navigator.of(pContext).pop(
            DoneEntry(
              date: DateTime(widget.today.year, widget.today.month, widget.today.day),
              costCents: parseCents(_cost.text),
              km: int.tryParse(_km.text.trim()),
            ),
          ),
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}

/// Saisie du kilométrage lu au compteur.
class _OdometerDialog extends StatefulWidget {
  const _OdometerDialog({this.initial});

  final int? initial;

  @override
  State<_OdometerDialog> createState() => _OdometerDialogState();
}

class _OdometerDialogState extends State<_OdometerDialog> {
  late final TextEditingController _km = TextEditingController(
    text: widget.initial?.toString() ?? '',
  );

  @override
  void dispose() {
    _km.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.odometerTitle),
      content: TextField(
        controller: _km,
        decoration: InputDecoration(labelText: vTexts.odometerField),
        keyboardType: TextInputType.number,
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(
          onPressed: () {
            final vValue = int.tryParse(_km.text.trim());
            Navigator.of(pContext).pop(vValue != null && vValue >= 0 ? vValue : null);
          },
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}

class _PriceDialog extends StatefulWidget {
  const _PriceDialog({this.initial});

  final int? initial;

  @override
  State<_PriceDialog> createState() => _PriceDialogState();
}

class _PriceDialogState extends State<_PriceDialog> {
  late final TextEditingController _price = TextEditingController(
    text: widget.initial == null
        ? ''
        : (widget.initial! / 100).toStringAsFixed(2).replaceAll('.', ','),
  );

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.priceChangeTitle),
      content: TextField(
        controller: _price,
        decoration: InputDecoration(labelText: vTexts.priceChangeField),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(
          onPressed: () {
            final vCents = parseCents(_price.text);
            Navigator.of(pContext).pop(vCents != null && vCents > 0 ? vCents : null);
          },
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}

/// Ce que la lecture de la facture a compris, et ce que l'appliquer changerait.
class _InvoiceDialog extends StatelessWidget {
  const _InvoiceDialog({required this.guess, required this.family});

  final InvoiceGuess guess;
  final DueFamily family;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vDate = guess.date;
    final vAmount = guess.amountCents;
    final vVendor = guess.vendor;
    final vWhat = switch (family) {
      DueFamily.subscription => vTexts.invoiceAppliesSubscription,
      DueFamily.upkeep => vTexts.invoiceAppliesUpkeep,
      DueFamily.warranty => vTexts.invoiceAppliesWarranty,
    };

    return AlertDialog(
      title: Text(vTexts.invoiceTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (vDate != null) Text(vTexts.invoiceDate(DateFormat.yMMMMd(vLanguage).format(vDate))),
          if (vAmount != null)
            Text(vTexts.invoiceAmount(formatMoney(vAmount, pLanguage: vLanguage))),
          if (vVendor != null) Text(vTexts.invoiceVendor(vVendor)),
          const SizedBox(height: 12),
          Text(vWhat),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(false), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('invoice-apply'),
          onPressed: () => Navigator.of(pContext).pop(true),
          child: Text(vTexts.invoiceApply),
        ),
      ],
    );
  }
}
