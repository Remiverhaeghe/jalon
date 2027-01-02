import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/accounting_pdf.dart';
import '../logic/declaration_sheet.dart';
import '../logic/money.dart';
import '../logic/tax_receipts.dart';
import '../logic/text_pdf.dart';
import '../logic/year_tax_summary.dart';
import '../state/settings_controller.dart';
import '../storage/file_sharer.dart';
import 'receipt_dialog.dart';
import 'rental_accounting_export.dart';
import 'expandable_text.dart';

/// Libellé d'une case, dans la langue de l'appli.
String declarationBoxLabel(AppLocalizations pTexts, DeclarationBoxKind pKind) => switch (pKind) {
  DeclarationBoxKind.salaries => pTexts.declSalaries,
  DeclarationBoxKind.line211 => pTexts.rentalLine211,
  DeclarationBoxKind.line221 => pTexts.rentalLine221,
  DeclarationBoxKind.line222 => pTexts.rentalLine222,
  DeclarationBoxKind.line223 => pTexts.rentalLine223,
  DeclarationBoxKind.line224 => pTexts.rentalLine224,
  DeclarationBoxKind.line224b => pTexts.rentalLine224b,
  DeclarationBoxKind.line227 => pTexts.rentalLine227,
  DeclarationBoxKind.line229 => pTexts.rentalLine229,
  DeclarationBoxKind.line250 => pTexts.rentalLine250,
  DeclarationBoxKind.realProfit => pTexts.declRealProfit,
  DeclarationBoxKind.globalDeficit => pTexts.declGlobalDeficit,
  DeclarationBoxKind.carriedDeficit => pTexts.declCarriedDeficit,
  DeclarationBoxKind.microRents => pTexts.declMicroRents,
  DeclarationBoxKind.furnishedRents => pTexts.declFurnishedRents,
  DeclarationBoxKind.donations => receiptKindLabel(pTexts, ReceiptKind.donation),
  DeclarationBoxKind.homeHelp => receiptKindLabel(pTexts, ReceiptKind.homeHelp),
  DeclarationBoxKind.childcare => receiptKindLabel(pTexts, ReceiptKind.childcare),
};

String declarationFormLabel(AppLocalizations pTexts, DeclarationForm pForm) => switch (pForm) {
  DeclarationForm.f2044 => pTexts.declForm2044,
  DeclarationForm.f2042 => pTexts.declForm2042,
  DeclarationForm.f2042c => pTexts.declForm2042c,
};

/// Lignes du bilan de l'année (clé, libellé, montant) ; vide quand il n'y a rien à résumer.
List<(String, String, String)> declarationSummaryRows(
  AppLocalizations pTexts,
  YearTaxSummary pSummary,
  String Function(int) pMoney,
) {
  if (pSummary.isEmpty) {
    return const [];
  }

  return [
    if (pSummary.rents > 0) ...[
      ('rents', pTexts.declSummaryRents, pMoney(pSummary.rents)),
      if (pSummary.charges > 0) ('charges', pTexts.declSummaryCharges, pMoney(pSummary.charges)),
      (
        'taxable',
        pSummary.microBetter ? pTexts.declSummaryTaxableMicro : pTexts.declSummaryTaxableReal,
        pMoney(pSummary.taxable),
      ),
    ],
    if (pSummary.receiptsBenefit > 0)
      ('benefit', pTexts.declSummaryBenefit, pMoney(pSummary.receiptsBenefit)),
    if (pSummary.installmentPaid > 0)
      ('installment', pTexts.declSummaryInstallment, pMoney(pSummary.installmentPaid)),
  ];
}

/// La page à imprimer : un intertitre par formulaire, une ligne par case (`#` = intertitre).
List<String> declarationPdfLines(
  AppLocalizations pTexts,
  List<DeclarationBox> pBoxes,
  String Function(int) pMoney, {
  YearTaxSummary? pSummary,
}) {
  final rLines = <String>[];
  final vSummary = pSummary == null ? const [] : declarationSummaryRows(pTexts, pSummary, pMoney);
  if (vSummary.isNotEmpty) {
    rLines.add('# ${pTexts.declSummaryTitle}');
    for (final (_, vLabel, vValue) in vSummary) {
      rLines.add('$vLabel : $vValue');
    }
    rLines.add('');
  }
  for (final vForm in DeclarationForm.values) {
    final vOfForm = [
      for (final vBox in pBoxes)
        if (vBox.form == vForm) vBox,
    ];
    if (vOfForm.isEmpty) {
      continue;
    }
    rLines.add('# ${declarationFormLabel(pTexts, vForm)}');
    for (final vBox in vOfForm) {
      rLines.add(
        pTexts.rentalLine(vBox.code, declarationBoxLabel(pTexts, vBox.kind), pMoney(vBox.cents)),
      );
    }
    rLines.add('');
  }
  rLines.add(pTexts.rentalCheck);

  return rLines;
}

/// Toutes les cases de la déclaration d'une année, avec le PDF à imprimer.
class DeclarationScreen extends StatefulWidget {
  const DeclarationScreen({
    super.key,
    required this.settings,
    this.clock = DateTime.now,
    this.sharer = const SystemFileSharer(),
  });

  final SettingsController settings;
  final DateTime Function() clock;
  final FileSharer sharer;

  @override
  State<DeclarationScreen> createState() => _DeclarationScreenState();
}

class _DeclarationScreenState extends State<DeclarationScreen> {
  late int _year = widget.clock().year;

  List<DeclarationBox> get _boxes => declarationBoxes(
    widget.settings.rental,
    widget.settings.taxReceipts,
    _year,
    pSalaryCents: declaredSalaryCents(widget.settings.payslips, _year),
  );

  YearTaxSummary get _summary => yearTaxSummary(
    widget.settings.rental,
    widget.settings.taxReceipts,
    widget.settings.taxInstallmentCents,
    _year,
  );

  Future<void> _share(AppLocalizations pTexts, String pLanguage) async {
    final vLines = declarationPdfLines(
      pTexts,
      _boxes,
      (pCents) => formatMoney(pCents, pLanguage: pLanguage),
      pSummary: _summary,
    );
    final vBytes = await buildTextPdf(pTexts.declPdfTitle(_year), vLines);
    await widget.sharer.shareBytes('declaration-$_year.pdf', vBytes, pMime: 'application/pdf');
  }

  /// Les chiffres clés de l'année, en tête de page.
  List<Widget> _summaryTiles(AppLocalizations pTexts, String pLanguage) {
    final vRows = declarationSummaryRows(
      pTexts,
      _summary,
      (pCents) => formatMoney(pCents, pLanguage: pLanguage),
    );
    if (vRows.isEmpty) {
      return const [];
    }

    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: Text(pTexts.declSummaryTitle, style: Theme.of(context).textTheme.titleSmall),
      ),
      for (final (vKey, vLabel, vValue) in vRows)
        ListTile(
          key: Key('decl-summary-$vKey'),
          dense: true,
          title: Text(vLabel),
          trailing: Text(vValue),
        ),
      const Divider(),
    ];
  }

  /// La même page en PDF chiffré par un mot de passe, pour l'envoyer au comptable.
  Future<void> _shareSealed(
    BuildContext pContext,
    AppLocalizations pTexts,
    String pLanguage,
  ) async {
    final vPassword = await askAccountingPassword(pContext);
    if (vPassword == null) {
      return;
    }
    final vBytes = await buildAccountingPdf(
      pTitle: pTexts.declPdfTitle(_year),
      pLines: declarationPdfLines(
        pTexts,
        _boxes,
        (pCents) => formatMoney(pCents, pLanguage: pLanguage),
      ),
      pPassword: vPassword,
    );
    await widget.sharer.shareBytes(
      'declaration-$_year-chiffre.pdf',
      vBytes,
      pMime: 'application/pdf',
    );
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.declTitle)),
      body: ListenableBuilder(
        listenable: widget.settings,
        builder: (pContext, _) {
          final vBoxes = _boxes;

          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    key: const Key('decl-previous'),
                    tooltip: vTexts.receiptsPreviousYear,
                    icon: const Icon(Icons.skip_previous),
                    onPressed: () => setState(() => _year--),
                  ),
                  Text(
                    vTexts.receiptsOfYear(_year),
                    style: Theme.of(pContext).textTheme.titleMedium,
                  ),
                  IconButton(
                    key: const Key('decl-next'),
                    tooltip: vTexts.receiptsNextYear,
                    icon: const Icon(Icons.skip_next),
                    onPressed: () => setState(() => _year++),
                  ),
                ],
              ),
              ..._summaryTiles(vTexts, vLanguage),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: ExpandableText(
                  vTexts.declHint,
                  style: Theme.of(pContext).textTheme.bodySmall,
                ),
              ),
              if (vBoxes.isEmpty)
                Padding(
                  key: const Key('decl-empty'),
                  padding: const EdgeInsets.all(16),
                  child: ExpandableText(vTexts.declEmpty),
                ),
              for (final vForm in DeclarationForm.values)
                if (vBoxes.any((pBox) => pBox.form == vForm)) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Text(
                      declarationFormLabel(vTexts, vForm),
                      style: Theme.of(pContext).textTheme.titleSmall,
                    ),
                  ),
                  for (final vBox in vBoxes.where((pBox) => pBox.form == vForm))
                    ListTile(
                      key: Key('decl-box-${vBox.code}'),
                      dense: true,
                      leading: Text(vBox.code, style: Theme.of(pContext).textTheme.titleMedium),
                      title: Text(declarationBoxLabel(vTexts, vBox.kind)),
                      trailing: Text(formatMoney(vBox.cents, pLanguage: vLanguage)),
                    ),
                ],
              if (vBoxes.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        key: const Key('decl-share'),
                        onPressed: () => _share(vTexts, vLanguage),
                        icon: const Icon(Icons.print_outlined),
                        label: Text(vTexts.declShare),
                      ),
                      OutlinedButton.icon(
                        key: const Key('decl-share-sealed'),
                        onPressed: () => _shareSealed(pContext, vTexts, vLanguage),
                        icon: const Icon(Icons.lock_outline),
                        label: Text(vTexts.declShareSealed),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
