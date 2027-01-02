import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/papers.dart';
import '../state/papers_controller.dart';
import 'paper_shelf.dart';
import '../logic/accounting_pdf.dart';
import '../logic/declaration_checklist.dart';
import '../logic/declaration_gaps.dart';
import '../logic/declaration_sheet.dart';
import '../logic/due.dart';
import '../logic/money.dart';
import '../logic/profiles.dart';
import '../logic/rental_reminder.dart';
import '../state/items_controller.dart';
import '../state/settings_controller.dart';
import '../storage/file_sharer.dart';
import 'declaration_screen.dart';
import 'receipt_dialog.dart';
import 'rental_dialogs.dart';
import 'rental_accounting_export.dart';
import 'tax_receipts_screen.dart';
import 'unit_year_screen.dart';
import 'year_budget_screen.dart';

/// Impôts : la déclaration, les reçus et le budget de l'année au même endroit, ce qui manque avant
/// de déclarer et le dossier du comptable en un PDF chiffré.
class TaxHubScreen extends StatelessWidget {
  const TaxHubScreen({
    super.key,
    required this.items,
    required this.settings,
    this.readPhoto,
    this.sharer = const SystemFileSharer(),
    this.papers,
  });

  final ItemsController items;
  final SettingsController settings;
  final Future<String?> Function()? readPhoto;
  final FileSharer sharer;
  final PapersController? papers;

  Future<void> _push(BuildContext pContext, Widget pScreen) =>
      Navigator.of(pContext).push(MaterialPageRoute<void>(builder: (_) => pScreen));

  /// Pose le rappel annuel de la déclaration dans les échéances d'après [pZone], s'il n'y est pas.
  Future<void> _ensureReminder(BuildContext pContext, DeclarationZone pZone) async {
    final vTexts = AppLocalizations.of(pContext);
    final vMessenger = ScaffoldMessenger.of(pContext);
    if (items.items.any((pItem) => pItem.name == vTexts.rentalReminderName)) {
      return;
    }
    await items.save(
      declarationReminder(
        pId: items.newId(),
        pName: vTexts.rentalReminderName,
        pNote: vTexts.rentalReminderNote,
        pNow: items.now,
        pZone: pZone,
      ),
    );
    if (!pContext.mounted) {
      return;
    }
    final vDate = DateFormat.yMMMMd(Localizations.localeOf(pContext).toString());
    vMessenger.showSnackBar(
      SnackBar(
        content: Text(
          vTexts.rentalReminderAdded(vDate.format(nextDeclarationDeadline(items.now, pZone))),
        ),
      ),
    );
  }

  /// Déclaration de l'année et reçus du profil affiché, en un PDF chiffré par un mot de passe.
  Future<void> _sendToAccountant(BuildContext pContext) async {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vYear = items.now.year;
    final vPassword = await askAccountingPassword(pContext);
    if (vPassword == null) {
      return;
    }
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
    final vReceipts = inView(settings.taxReceipts, settings.profileView, (pOne) => pOne.ownerId);
    final vYearReceipts = [
      for (final vReceipt in vReceipts)
        if (vReceipt.date.year == vYear) vReceipt,
    ]..sort((pA, pB) => pA.date.compareTo(pB.date));
    final vDate = DateFormat.yMd(vLanguage);
    final vBoxes = declarationBoxes(
      settings.rental,
      vReceipts,
      vYear,
      pSalaryCents: declaredSalaryCents(settings.payslips, vYear),
    );
    final vBytes = await buildAccountingPdf(
      pTitle: vTexts.declPdfTitle(vYear),
      pLines: [
        ...declarationPdfLines(vTexts, vBoxes, money),
        if (vYearReceipts.isNotEmpty) '# ${vTexts.receiptsOfYear(vYear)}',
        for (final vReceipt in vYearReceipts)
          '${vDate.format(vReceipt.date)} - ${receiptKindLabel(vTexts, vReceipt.kind)}'
              '${vReceipt.label.isEmpty ? '' : ' - ${vReceipt.label}'} - ${money(vReceipt.cents)}',
      ],
      pPassword: vPassword,
    );
    await sharer.shareBytes('dossier-comptable-$vYear.pdf', vBytes, pMime: 'application/pdf');
  }

  String _stepLabel(AppLocalizations pTexts, DeclarationStep pStep) => switch (pStep) {
    DeclarationStep.rents => pTexts.taxCheckRents,
    DeclarationStep.expenses => pTexts.taxCheckExpenses,
    DeclarationStep.receipts => pTexts.taxCheckReceipts,
    DeclarationStep.installment => pTexts.taxCheckInstallment,
    DeclarationStep.notice => pTexts.taxCheckNotice,
  };

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vYear = items.now.year;

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.taxHubTitle)),
      body: ListenableBuilder(
        listenable: settings,
        builder: (pContext, _) {
          final vGaps = declarationGaps(settings.rental, settings.taxReceipts, vYear);

          final vDeadline = nextDeclarationDeadline(
            items.now,
            settings.taxZone ?? DeclarationZone.first,
          );
          final vDays = daysUntil(vDeadline, items.now);

          return ListView(
            children: [
              if (papers != null)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: PaperShelf(papers: papers!, kinds: const {PaperKind.taxNotice}),
                ),
              if (vDays <= 60)
                ListTile(
                  key: const Key('tax-deadline'),
                  leading: const Icon(Icons.event_outlined),
                  subtitle: settings.taxZone == null ? Text(vTexts.taxHubDeadlineZone) : null,
                  onTap: () async {
                    final vZone = await askDeclarationZone(pContext);
                    if (vZone != null) {
                      await settings.setTaxZone(vZone);
                      if (pContext.mounted) {
                        await _ensureReminder(pContext, vZone);
                      }
                    }
                  },
                  title: Text(
                    (settings.taxZone == null
                        ? vTexts.taxHubDeadlineEarliest
                        : vTexts.taxHubDeadline)(
                      DateFormat.yMMMMd(
                        Localizations.localeOf(pContext).toString(),
                      ).format(vDeadline),
                      vDays,
                    ),
                  ),
                ),
              for (final vGap in vGaps)
                ListTile(
                  key: Key('tax-gap-${vGap.name}'),
                  leading: const Icon(Icons.warning_amber_outlined),
                  title: Text(switch (vGap) {
                    DeclarationGap.rentsMissing => vTexts.taxHubGapRents(vYear),
                    DeclarationGap.receiptsMissing => vTexts.taxHubGapReceipts(vYear, vYear - 1),
                  }),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(
                  vTexts.taxChecklistTitle(vYear),
                  style: Theme.of(pContext).textTheme.titleSmall,
                ),
              ),
              for (final vStep in DeclarationStep.values)
                CheckboxListTile(
                  key: Key('tax-check-${vStep.name}'),
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(_stepLabel(vTexts, vStep)),
                  value: settings.declarationChecks(vYear).contains(vStep),
                  onChanged: (pValue) =>
                      settings.setDeclarationCheck(vYear, vStep, pChecked: pValue ?? false),
                ),
              const Divider(),
              ListTile(
                key: const Key('tax-declaration'),
                leading: const Icon(Icons.fact_check_outlined),
                title: Text(vTexts.declTitle),
                onTap: () => _push(
                  pContext,
                  DeclarationScreen(settings: settings, clock: () => items.now, sharer: sharer),
                ),
              ),
              ListTile(
                key: const Key('tax-receipts'),
                leading: const Icon(Icons.receipt_long_outlined),
                title: Text(vTexts.receiptsTitle),
                onTap: () => _push(
                  pContext,
                  TaxReceiptsScreen(
                    settings: settings,
                    clock: () => items.now,
                    readPhoto: readPhoto,
                    sharer: sharer,
                  ),
                ),
              ),
              ListTile(
                key: const Key('tax-budget'),
                leading: const Icon(Icons.event_note_outlined),
                title: Text(vTexts.yearBudgetTitle),
                onTap: () => _push(
                  pContext,
                  YearBudgetScreen(items: items, settings: settings, readPhoto: readPhoto),
                ),
              ),
              ListTile(
                key: const Key('tax-units'),
                leading: const Icon(Icons.real_estate_agent_outlined),
                title: Text(vTexts.taxHubUnits),
                onTap: () =>
                    _push(pContext, UnitYearScreen(settings: settings, clock: () => items.now)),
              ),
              ListTile(
                key: const Key('tax-accountant'),
                leading: const Icon(Icons.lock_outline),
                title: Text(vTexts.taxHubAccountant),
                subtitle: Text(vTexts.taxHubAccountantNote),
                onTap: () => _sendToAccountant(pContext),
              ),
            ],
          );
        },
      ),
    );
  }
}
