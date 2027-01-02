/// Aide à la déclaration : toutes les cases à remplir pour une année, réunies au même endroit
/// (revenus fonciers de la 2044, report sur la 2042, location meublée, dons et crédits d'impôt).
/// Les montants viennent des écrans existants ; rien n'est recalculé ici, seulement rassemblé.
/// Ce sont des aides au calcul, pas un conseil fiscal.
library;

import 'payslips.dart';
import 'rental.dart';
import 'rental_tax.dart';
import 'tax_receipts.dart';

/// Formulaire où se trouve la case.
enum DeclarationForm { f2044, f2042, f2042c }

/// Ce que la case représente : sert à choisir le libellé dans la langue de l'appli.
enum DeclarationBoxKind {
  salaries,
  line211,
  line221,
  line222,
  line223,
  line224,
  line224b,
  line227,
  line229,
  line250,
  realProfit,
  globalDeficit,
  carriedDeficit,
  microRents,
  furnishedRents,
  donations,
  homeHelp,
  childcare,
}

/// Une case : le formulaire, son numéro, ce qu'elle contient et le montant en centimes.
class DeclarationBox {
  const DeclarationBox(this.form, this.code, this.kind, this.cents);

  final DeclarationForm form;
  final String code;
  final DeclarationBoxKind kind;
  final int cents;
}

/// Les cases à remplir pour [pYear], dans l'ordre du formulaire ; une case à zéro n'est pas
/// listée. Le report sur la 2042 donne le résultat au réel (4BA, 4BC, 4BB) et les loyers bruts du
/// micro-foncier (4BE) quand il reste possible.
List<DeclarationBox> declarationBoxes(
  RentalData pRental,
  Iterable<TaxReceipt> pReceipts,
  int pYear, {
  int pSalaryCents = 0,
}) {
  final rBoxes = <DeclarationBox>[];
  void add(DeclarationForm pForm, String pCode, DeclarationBoxKind pKind, int pCents) {
    if (pCents != 0) {
      rBoxes.add(DeclarationBox(pForm, pCode, pKind, pCents));
    }
  }

  add(DeclarationForm.f2042, '1AJ', DeclarationBoxKind.salaries, pSalaryCents);
  if (pRental.units.any((pUnit) => pUnit.kind == RentalKind.unfurnished)) {
    final vFoncier = foncierReturn(pRental, pYear);
    add(DeclarationForm.f2044, '211', DeclarationBoxKind.line211, vFoncier.rents);
    add(DeclarationForm.f2044, '221', DeclarationBoxKind.line221, vFoncier.management);
    add(DeclarationForm.f2044, '222', DeclarationBoxKind.line222, vFoncier.flatManagement);
    add(DeclarationForm.f2044, '223', DeclarationBoxKind.line223, vFoncier.insurance);
    add(DeclarationForm.f2044, '224', DeclarationBoxKind.line224, vFoncier.works);
    add(DeclarationForm.f2044, '224 bis', DeclarationBoxKind.line224b, vFoncier.energyWorks);
    add(DeclarationForm.f2044, '227', DeclarationBoxKind.line227, vFoncier.propertyTax);
    add(DeclarationForm.f2044, '229', DeclarationBoxKind.line229, vFoncier.coproProvisions);
    add(DeclarationForm.f2044, '250', DeclarationBoxKind.line250, vFoncier.interest);
    add(DeclarationForm.f2042, '4BA', DeclarationBoxKind.realProfit, vFoncier.realTaxable);
    add(DeclarationForm.f2042, '4BC', DeclarationBoxKind.globalDeficit, vFoncier.globalDeficit);
    add(DeclarationForm.f2042, '4BB', DeclarationBoxKind.carriedDeficit, vFoncier.carriedDeficit);
    if (vFoncier.microAllowed) {
      add(DeclarationForm.f2042, '4BE', DeclarationBoxKind.microRents, vFoncier.rents);
    }
  }
  if (pRental.units.any((pUnit) => pUnit.kind == RentalKind.furnished)) {
    final vFurnished = furnishedReturn(pRental, pYear);
    if (vFurnished.microAllowed) {
      add(DeclarationForm.f2042c, '5ND', DeclarationBoxKind.furnishedRents, vFurnished.rents);
    }
  }
  for (final vTotal in receiptTotals(pReceipts, pYear)) {
    final vKind = switch (vTotal.kind) {
      ReceiptKind.donation => DeclarationBoxKind.donations,
      ReceiptKind.homeHelp => DeclarationBoxKind.homeHelp,
      ReceiptKind.childcare => DeclarationBoxKind.childcare,
    };
    add(DeclarationForm.f2042, vTotal.kind.box, vKind, vTotal.keptCents);
  }

  return rBoxes;
}

/// Les salaires de l'année [pYear] pour la case 1AJ : le net imposable cumulé lu sur le dernier
/// bulletin de l'année (celui de décembre quand il est là), 0 sans bulletin lu.
int declaredSalaryCents(Iterable<PayslipFacts> pPayslips, int pYear) {
  PayslipFacts? vLast;
  for (final vOne in pPayslips) {
    if (vOne.period.year == pYear &&
        (vOne.yearTaxableCents ?? 0) > 0 &&
        (vLast == null || vOne.period.isAfter(vLast.period))) {
      vLast = vOne;
    }
  }

  return vLast?.yearTaxableCents ?? 0;
}
