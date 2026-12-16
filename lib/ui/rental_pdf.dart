import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/rental.dart';
import '../logic/rental_tax.dart';

/// Lignes de la 2044 qu'on remplit : numéro, libellé et montant ; partagées par la carte de
/// l'écran et la fiche PDF.
List<(String, String, int)> foncierRows(AppLocalizations pTexts, FoncierReturn pLines) => [
  ('211', pTexts.rentalLine211, pLines.rents),
  ('221', pTexts.rentalLine221, pLines.management),
  ('222', pTexts.rentalLine222, pLines.flatManagement),
  ('223', pTexts.rentalLine223, pLines.insurance),
  ('224', pTexts.rentalLine224, pLines.works),
  ('224 bis', pTexts.rentalLine224b, pLines.energyWorks),
  ('227', pTexts.rentalLine227, pLines.propertyTax),
  ('229', pTexts.rentalLine229, pLines.coproProvisions),
  ('250', pTexts.rentalLine250, pLines.interest),
];

/// La fiche de l'année à garder ou à imprimer pour remplir la déclaration : chaque logement avec
/// ses loyers et ses dépenses, puis la 2044 (location vide) et le partage du meublé. Une ligne qui
/// commence par « # » est un intertitre de `buildTextPdf`.
List<String> rentalPdfLines(
  AppLocalizations pTexts,
  RentalData pData,
  int pYear,
  String pLocale,
  String Function(int) pMoney,
) {
  final vDate = DateFormat.yMMMd(pLocale);
  final rLines = <String>[];
  for (final vUnit in pData.units) {
    final vRent = pData.rentOf(vUnit.id, pYear);
    rLines
      ..add(
        '# ${vUnit.name} · '
        '${vUnit.kind == RentalKind.furnished ? pTexts.rentalFurnished : pTexts.rentalUnfurnished}',
      )
      ..add(pTexts.rentalRents(pYear, vRent == 0 ? '—' : pMoney(vRent)));
    for (final vExpense in pData.expensesOf(vUnit.id, pYear)) {
      final vKind = pTexts.rentalKindName(vExpense.kind.name);
      rLines.add(
        '${vDate.format(vExpense.paidOn)} · '
        '${vExpense.label.isEmpty ? vKind : '${vExpense.label} · $vKind'} · '
        '${pMoney(vExpense.amountCents)}',
      );
    }
    rLines.add('');
  }
  if (pData.units.any((pUnit) => pUnit.kind == RentalKind.unfurnished)) {
    final vLines = foncierReturn(pData, pYear);
    rLines
      ..add('# ${pTexts.rentalReturnTitle(pYear)}')
      ..add(pTexts.rentalWorksToDeclare(pMoney(vLines.works + vLines.energyWorks)))
      ..addAll([
        for (final (vLine, vLabel, vAmount) in foncierRows(pTexts, vLines))
          if (vAmount != 0) pTexts.rentalLine(vLine, vLabel, pMoney(vAmount)),
      ]);
    if (vLines.notDeductible > 0) {
      rLines.add(pTexts.rentalNotDeductible(pMoney(vLines.notDeductible)));
    }
    rLines.add(
      vLines.globalDeficit > 0
          ? pTexts.rentalGlobalDeficit(pMoney(vLines.globalDeficit))
          : pTexts.rentalProfit(pMoney(vLines.realTaxable)),
    );
    if (vLines.carriedDeficit > 0) {
      rLines.add(pTexts.rentalCarried(pMoney(vLines.carriedDeficit)));
    }
    rLines.add(
      vLines.microAllowed ? pTexts.rentalMicro(pMoney(vLines.microTaxable)) : pTexts.rentalMicroNo,
    );
    if (vLines.rents > 0) {
      rLines.add(vLines.realIsBetter ? pTexts.rentalBetterReal : pTexts.rentalBetterMicro);
    }
    rLines.add('');
  }
  if (pData.units.any((pUnit) => pUnit.kind == RentalKind.furnished)) {
    final vSummary = furnishedReturn(pData, pYear);
    rLines
      ..add('# ${pTexts.rentalFurnishedTitle(pYear)}')
      ..add(pTexts.rentalFurnishedNow(pMoney(vSummary.deductibleNow)))
      ..add(pTexts.rentalFurnishedLater(pMoney(vSummary.toDepreciate)));
    if (vSummary.notDeductible > 0) {
      rLines.add(pTexts.rentalNotDeductible(pMoney(vSummary.notDeductible)));
    }
    rLines
      ..add(
        vSummary.microAllowed
            ? pTexts.rentalFurnishedMicro(pMoney(vSummary.microTaxable))
            : pTexts.rentalFurnishedMicroNo,
      )
      ..add('');
  }
  rLines.add(pTexts.rentalCheck);

  return rLines;
}
