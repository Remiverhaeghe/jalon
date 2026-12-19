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

/// Libellé d'une case, dans la langue de l'appli.
String declarationBoxLabel(AppLocalizations pTexts, DeclarationBoxKind pKind) => switch (pKind) {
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

/// La page à imprimer : un intertitre par formulaire, une ligne par case (`#` = intertitre).
List<String> declarationPdfLines(
  AppLocalizations pTexts,
  List<DeclarationBox> pBoxes,
  String Function(int) pMoney,
) {
  final rLines = <String>[];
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

  List<DeclarationBox> get _boxes =>
      declarationBoxes(widget.settings.rental, widget.settings.taxReceipts, _year);

  Future<void> _share(AppLocalizations pTexts, String pLanguage) async {
    final vLines = declarationPdfLines(
      pTexts,
      _boxes,
      (pCents) => formatMoney(pCents, pLanguage: pLanguage),
    );
    final vBytes = await buildTextPdf(pTexts.declPdfTitle(_year), vLines);
    await widget.sharer.shareBytes('declaration-$_year.pdf', vBytes, pMime: 'application/pdf');
  }

  /// Les chiffres clés de l'année, en tête de page.
  List<Widget> _summaryTiles(AppLocalizations pTexts, String pLanguage) {
    final vSummary = yearTaxSummary(
      widget.settings.rental,
      widget.settings.taxReceipts,
      widget.settings.taxInstallmentCents,
      _year,
    );
    if (vSummary.isEmpty) {
      return const [];
    }
    String money(int pCents) => formatMoney(pCents, pLanguage: pLanguage);
    Widget line(String pKey, String pLabel, String pValue) => ListTile(
      key: Key('decl-summary-$pKey'),
      dense: true,
      title: Text(pLabel),
      trailing: Text(pValue),
    );

    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: Text(pTexts.declSummaryTitle, style: Theme.of(context).textTheme.titleSmall),
      ),
      if (vSummary.rents > 0) ...[
        line('rents', pTexts.declSummaryRents, money(vSummary.rents)),
        if (vSummary.charges > 0)
          line('charges', pTexts.declSummaryCharges, money(vSummary.charges)),
        line(
          'taxable',
          vSummary.microBetter ? pTexts.declSummaryTaxableMicro : pTexts.declSummaryTaxableReal,
          money(vSummary.taxable),
        ),
      ],
      if (vSummary.receiptsBenefit > 0)
        line('benefit', pTexts.declSummaryBenefit, money(vSummary.receiptsBenefit)),
      if (vSummary.installmentPaid > 0)
        line('installment', pTexts.declSummaryInstallment, money(vSummary.installmentPaid)),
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
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => setState(() => _year--),
                  ),
                  Text(
                    vTexts.receiptsOfYear(_year),
                    style: Theme.of(pContext).textTheme.titleMedium,
                  ),
                  IconButton(
                    key: const Key('decl-next'),
                    tooltip: vTexts.receiptsNextYear,
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => setState(() => _year++),
                  ),
                ],
              ),
              ..._summaryTiles(vTexts, vLanguage),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(vTexts.declHint, style: Theme.of(pContext).textTheme.bodySmall),
              ),
              if (vBoxes.isEmpty)
                Padding(
                  key: const Key('decl-empty'),
                  padding: const EdgeInsets.all(16),
                  child: Text(vTexts.declEmpty),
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
