/// Contrôle de cohérence d'une facture sur son texte : hors taxes plus TVA doit faire le total
/// toutes taxes, et le net à payer doit être ce total moins le chèque énergie déduit. Ne juge que
/// ce qui est écrit : un total absent n'est ni bon ni faux.
library;

import 'tax_notice.dart';

/// Ce qu'a donné le contrôle d'une facture.
class BillCoherence {
  const BillCoherence({required this.checked, required this.failed, this.chequeCents});

  /// Nombre de rapprochements faits, et ceux qui ne tombent pas juste.
  final int checked;
  final int failed;

  /// Chèque énergie déduit sur la facture, en centimes ; null quand elle n'en parle pas.
  final int? chequeCents;

  /// Vrai quand au moins un rapprochement a été fait et qu'aucun n'est faux.
  bool get ok => checked > 0 && failed == 0;
}

/// Tolérance d'arrondi entre deux montants : 2 centimes.
const _tolerance = 2;

final _amountAtEnd = RegExp(r'(-?(?:\d{1,3}(?:[  ]\d{3})+|\d+))[.,](\d{2})\s*(?:€|eur\w*)?\s*$');

int? _lastAmount(String pLine) {
  final vMatch = _amountAtEnd.firstMatch(pLine);
  if (vMatch == null) {
    return null;
  }
  final vEuros = int.parse(vMatch.group(1)!.replaceAll(RegExp(r'[  ]'), ''));
  final vCents = int.parse(vMatch.group(2)!);

  return vEuros < 0 || vMatch.group(1)!.startsWith('-')
      ? -(vEuros.abs() * 100 + vCents)
      : vEuros * 100 + vCents;
}

int? _amountOf(List<String> pLines, RegExp pLabel) {
  for (final vLine in pLines) {
    if (pLabel.hasMatch(vLine)) {
      final vAmount = _lastAmount(vLine);
      if (vAmount != null) {
        return vAmount;
      }
    }
  }

  return null;
}

final _labelHt = RegExp(r'^\s*(?:total|montant|sous-total)\s+(?:ht|hors taxes?)\b');
final _labelVat = RegExp(r'^\s*(?:total\s+|montant\s+)?tva\b');
final _labelTtc = RegExp(r'^\s*(?:total|montant)\s+(?:ttc|toutes taxes)\b');
final _labelNet = RegExp(r'^\s*(?:net|total|montant|reste)\s+a\s+payer\b');
final _labelCheque = RegExp(r'cheque\s+energie');

/// Contrôle le texte d'une facture.
BillCoherence checkBillCoherence(String pText) {
  final vLines = foldKeepingLayout(pText).split('\n');
  final vHt = _amountOf(vLines, _labelHt);
  final vVat = _amountOf(vLines, _labelVat);
  final vTtc = _amountOf(vLines, _labelTtc);
  final vNet = _amountOf(vLines, _labelNet);
  final vChequeRaw = _amountOf(vLines, _labelCheque);
  final vCheque = vChequeRaw?.abs();
  var vChecked = 0;
  var vFailed = 0;
  void compare(int pA, int pB) {
    vChecked++;
    if ((pA - pB).abs() > _tolerance) {
      vFailed++;
    }
  }

  if (vHt != null && vVat != null && vTtc != null) {
    compare(vHt + vVat, vTtc);
  }
  if (vTtc != null && vNet != null && vCheque != null && vCheque > 0) {
    compare(vTtc - vCheque, vNet);
  }

  return BillCoherence(checked: vChecked, failed: vFailed, chequeCents: vCheque);
}

/// Hausse de [pBefore] à [pAfter] en pourcentage entier, quand elle atteint [pMinPercent] ; null
/// sinon (baisse, petite hausse, ancien montant nul).
int? priceRisePercent(int pBefore, int pAfter, {int pMinPercent = 10}) {
  if (pBefore <= 0 || pAfter <= pBefore) {
    return null;
  }
  final vPercent = ((pAfter - pBefore) * 100 / pBefore).round();

  return vPercent >= pMinPercent ? vPercent : null;
}
