/// Lecture d'un relevé d'épargne en bourse ou salariale (PEA, compte-titres, PEE, PERCO, PER) : le
/// produit, la valeur totale et sa date. Aucun numéro de compte ni nom n'est gardé.
library;

import 'euro_amount.dart';
import 'net_worth.dart';
import 'tax_notice.dart';

typedef SavingsStatement = ({String plan, HoldingPlace place, int cents, DateTime? asOf});

final _total = RegExp(
  r'(?:total\s+(?:de\s+)?(?:votre\s+)?(?:epargne|avoirs|portefeuille|compte)|valeur\s+totale|'
  r'valorisation\s+(?:totale\s+)?(?:de\s+)?(?:votre\s+)?(?:portefeuille|compte|epargne)|'
  r'montant\s+total\s+de\s+vos\s+avoirs)'
  r'[^\n0-9]{0,50}(\d[\d .]*(?:,\d{2})?)\s*(?:€|eur)',
);
final _asOf = RegExp(r'\bau\s+(\d{2})/(\d{2})/(\d{4})');

({String plan, HoldingPlace place})? _planOf(String pFolded) {
  if (RegExp(r'\bpereco\b').hasMatch(pFolded)) {
    return (plan: 'PERECO', place: HoldingPlace.employeeSavings);
  }
  if (RegExp(r'\bperco\b').hasMatch(pFolded)) {
    return (plan: 'PERCO', place: HoldingPlace.employeeSavings);
  }
  if (RegExp(r'plan\s+d.?epargne\s+retraite').hasMatch(pFolded)) {
    return (plan: 'PER', place: HoldingPlace.employeeSavings);
  }
  if (RegExp(
    r'\bpee\b|plan\s+d.?epargne\s+(?:d.?)?entreprise|epargne\s+salariale',
  ).hasMatch(pFolded)) {
    return (plan: 'PEE', place: HoldingPlace.employeeSavings);
  }
  if (RegExp(r'\bpea\b|plan\s+d.?epargne\s+en\s+actions').hasMatch(pFolded)) {
    return (plan: 'PEA', place: HoldingPlace.stocks);
  }
  if (RegExp(r'compte[\s-]+titres?').hasMatch(pFolded)) {
    return (plan: 'CTO', place: HoldingPlace.stocks);
  }

  return null;
}

/// Ce que dit le relevé [pText] ; null quand le produit ou la valeur totale ne se lit pas.
SavingsStatement? readSavingsStatement(String pText) {
  final vFolded = foldKeepingLayout(pText);
  final vPlan = _planOf(vFolded);
  final vAmount = _total.firstMatch(vFolded)?.group(1);
  final vCents = vAmount == null ? null : parseEuroCents(vAmount);
  if (vPlan == null || vCents == null || vCents <= 0) {
    return null;
  }
  DateTime? vDay;
  if (_asOf.firstMatch(vFolded) case final RegExpMatch vMatch) {
    final vDate = DateTime(
      int.parse(vMatch.group(3)!),
      int.parse(vMatch.group(2)!),
      int.parse(vMatch.group(1)!),
    );
    vDay = vDate.month == int.parse(vMatch.group(2)!) ? vDate : null;
  }

  return (plan: vPlan.plan, place: vPlan.place, cents: vCents, asOf: vDay);
}
