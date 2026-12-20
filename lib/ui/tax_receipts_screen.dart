import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/due.dart';
import '../logic/money.dart';
import '../logic/profiles.dart';
import '../logic/tax_receipts.dart';
import '../state/items_controller.dart';
import '../state/settings_controller.dart';
import '../storage/file_sharer.dart';
import 'borne_mark.dart';
import 'receipt_dialog.dart';
import 'expandable_text.dart';

/// Reçus fiscaux de l'année (dons, emploi à domicile, garde d'enfant) : le total de chaque famille,
/// la case de la déclaration où le reporter et l'avantage estimé.
class TaxReceiptsScreen extends StatefulWidget {
  const TaxReceiptsScreen({
    super.key,
    required this.settings,
    this.clock = DateTime.now,
    this.readPhoto,
    this.sharer = const SystemFileSharer(),
    this.items,
  });

  final SettingsController settings;
  final DateTime Function() clock;

  /// Photo du reçu lue sur le téléphone ; absente sur la version web.
  final Future<String?> Function()? readPhoto;

  /// Envoi du fichier CSV de l'année vers une autre appli.
  final FileSharer sharer;

  /// Échéances où poser le rappel de décembre ; sans elles, pas de bouton de rappel.
  final ItemsController? items;

  @override
  State<TaxReceiptsScreen> createState() => _TaxReceiptsScreenState();
}

class _TaxReceiptsScreenState extends State<TaxReceiptsScreen> {
  late int _year = widget.clock().year;

  Future<void> _add(BuildContext pContext) async {
    final vNow = widget.clock();
    final vChoice = await askReceipt(
      pContext,
      DateTime(vNow.year, vNow.month, vNow.day),
      pReadPhoto: widget.readPhoto,
    );
    if (vChoice == null) {
      return;
    }
    await widget.settings.setTaxReceipts([
      TaxReceipt(
        id: vNow.microsecondsSinceEpoch.toString(),
        kind: vChoice.kind,
        date: vChoice.date,
        cents: vChoice.cents,
        label: vChoice.label,
        ownerId: ownerForNew(widget.settings.profileView),
      ),
      ...widget.settings.taxReceipts,
    ]);
    setState(() => _year = vChoice.date.year);
  }

  Future<void> _share() => widget.sharer.shareText(
    'jalon-recus-$_year.csv',
    exportReceiptsCsv(
      inView(
        widget.settings.taxReceipts,
        widget.settings.profileView,
        (pReceipt) => pReceipt.ownerId,
      ),
      _year,
    ),
    pMime: 'text/csv',
  );

  /// Pose le rappel annuel de décembre dans les échéances.
  Future<void> _addReminder(BuildContext pContext, ItemsController pItems) async {
    final vTexts = AppLocalizations.of(pContext);
    final vMessenger = ScaffoldMessenger.of(pContext);
    final vDate = DateFormat.yMMMMd(Localizations.localeOf(pContext).toString());
    await pItems.save(
      receiptsReminder(
        pId: pItems.newId(),
        pName: vTexts.receiptsReminderName,
        pNote: vTexts.receiptsReminderNote,
        pNow: pItems.now,
      ),
    );
    if (!mounted) {
      return;
    }
    setState(() {});
    vMessenger.showSnackBar(
      SnackBar(
        content: Text(vTexts.receiptsReminderAdded(vDate.format(nextReceiptsReminder(pItems.now)))),
      ),
    );
  }

  Future<void> _remove(TaxReceipt pReceipt) => widget.settings.setTaxReceipts([
    for (final vReceipt in widget.settings.taxReceipts)
      if (vReceipt.id != pReceipt.id) vReceipt,
  ]);

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vFormat = DateFormat.yMd(vLanguage);
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);

    return Scaffold(
      appBar: AppBar(
        title: Text(vTexts.receiptsTitle),
        actions: [
          IconButton(
            key: const Key('receipts-export'),
            tooltip: vTexts.receiptsExport,
            icon: const Icon(Icons.ios_share),
            onPressed: _share,
          ),
          if (widget.items case final ItemsController vItems
              when !vItems.items.any((pItem) => pItem.name == vTexts.receiptsReminderName))
            IconButton(
              key: const Key('receipts-reminder'),
              tooltip: vTexts.receiptsReminder,
              icon: const Icon(Icons.alarm_add_outlined),
              onPressed: () => _addReminder(pContext, vItems),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('receipt-add'),
        onPressed: () => _add(pContext),
        icon: const Icon(Icons.add),
        label: Text(vTexts.receiptAdd),
      ),
      body: ListenableBuilder(
        listenable: widget.settings,
        builder: (pContext, _) {
          final vAll = inView(
            widget.settings.taxReceipts,
            widget.settings.profileView,
            (pReceipt) => pReceipt.ownerId,
          );
          if (vAll.isEmpty) {
            return EmptyNote(
              text: vTexts.receiptsEmpty,
              icon: Icons.receipt_long_outlined,
              family: DueFamily.warranty,
            );
          }
          final vYearReceipts = [
            for (final vReceipt in vAll)
              if (vReceipt.date.year == _year) vReceipt,
          ];

          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 96),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    key: const Key('receipts-previous'),
                    tooltip: vTexts.receiptsPreviousYear,
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => setState(() => _year--),
                  ),
                  Text(
                    vTexts.receiptsOfYear(_year),
                    style: Theme.of(pContext).textTheme.titleMedium,
                  ),
                  IconButton(
                    key: const Key('receipts-next'),
                    tooltip: vTexts.receiptsNextYear,
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => setState(() => _year++),
                  ),
                ],
              ),
              if (_year == widget.clock().year && missingReceiptKinds(vAll, _year).isNotEmpty)
                Card(
                  key: const Key('receipts-missing'),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      vTexts.receiptsMissing(
                        missingReceiptKinds(
                          vAll,
                          _year,
                        ).map((pKind) => receiptKindLabel(vTexts, pKind)).join(', '),
                        _year,
                      ),
                    ),
                  ),
                ),
              for (final vTotal in receiptTotals(vAll, _year))
                if (vTotal.count > 0)
                  ListTile(
                    key: Key('receipt-total-${vTotal.kind.name}'),
                    title: Text(
                      vTexts.receiptTotalLine(
                        receiptKindLabel(vTexts, vTotal.kind),
                        money(vTotal.spentCents),
                      ),
                    ),
                    subtitle: Text(
                      vTexts.receiptBenefitLine(
                        vTotal.kind.box,
                        money(vTotal.benefitCents),
                        vTotal.kind.rate,
                      ),
                    ),
                  ),
              if (vYearReceipts.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: ExpandableText(
                    vTexts.receiptsDisclaimer,
                    style: Theme.of(pContext).textTheme.bodySmall,
                  ),
                ),
              for (final vReceipt in vYearReceipts)
                ListTile(
                  key: Key('receipt-${vReceipt.id}'),
                  title: Text(
                    vReceipt.label.isEmpty
                        ? receiptKindLabel(vTexts, vReceipt.kind)
                        : '${receiptKindLabel(vTexts, vReceipt.kind)} - ${vReceipt.label}',
                  ),
                  subtitle: Text('${vFormat.format(vReceipt.date)} - ${money(vReceipt.cents)}'),
                  trailing: IconButton(
                    key: Key('receipt-remove-${vReceipt.id}'),
                    tooltip: vTexts.deleteItem,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _remove(vReceipt),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
