/// Lecture des frais et des versements d'un relevé ou d'un contrat d'assurance vie : total versé,
/// frais de gestion annuels, frais sur versements et date d'effet. Aucun numéro de contrat ni nom
/// n'est gardé, seulement les chiffres.
library;

import 'euro_amount.dart';
import 'tax_notice.dart';

class LifeInsuranceCosts {
  const LifeInsuranceCosts({
    this.investedCents,
    this.annualFeeBp,
    this.entryFeeBp,
    this.openedOn,
  });

  /// Total des versements depuis l'ouverture.
  final int? investedCents;

  /// Frais de gestion annuels en points de base (0,85 % : 85).
  final int? annualFeeBp;

  /// Frais sur versements en points de base.
  final int? entryFeeBp;

  /// Date d'effet du contrat.
  final DateTime? openedOn;

  bool get isEmpty =>
      investedCents == null && annualFeeBp == null && entryFeeBp == null && openedOn == null;
}

final _percent = RegExp(r'(\d{1,2}(?:[.,]\d{1,3})?)\s*%');
final _euros = RegExp(r'(\d[\d .,\u00a0]*?)\s*(?:€|eur)');
final _date = RegExp(r'(\d{2})/(\d{2})/(\d{4})');

int? _basisPoints(String pLine, int pAfter) {
  final vMatch = _percent.firstMatch(pLine.substring(pAfter));
  final vValue = vMatch == null ? null : double.tryParse(vMatch.group(1)!.replaceAll(',', '.'));

  return vValue == null || vValue <= 0 || vValue > 10 ? null : (vValue * 100).round();
}

/// Ce qu'on lit des frais et versements dans [pText] ; null quand rien n'est lu.
LifeInsuranceCosts? readLifeInsuranceCosts(String pText) {
  int? vInvested;
  int? vFee;
  int? vEntry;
  DateTime? vOpened;
  for (final vLine in foldKeepingLayout(pText).split('\n')) {
    final vInvestedAt = RegExp(
      r'(?:total|cumul)\s+(?:des\s+)?versements?|versements?\s+cumules?',
    ).firstMatch(vLine);
    if (vInvestedAt != null && !vLine.contains('rappel')) {
      final vAmount = _euros.firstMatch(vLine.substring(vInvestedAt.end))?.group(1);
      final vCents = vAmount == null ? null : parseEuroCents(vAmount);
      if (vCents != null && vCents > 0) {
        vInvested = vCents;
      }
    }
    final vFeeAt = RegExp(r'frais\s+de\s+gestion').firstMatch(vLine);
    if (vFeeAt != null) {
      vFee = _basisPoints(vLine, vFeeAt.end) ?? vFee;
    }
    final vEntryAt = RegExp(r'frais\s+(?:sur|d.?entree\s+sur)\s+versements?').firstMatch(vLine);
    if (vEntryAt != null) {
      vEntry = _basisPoints(vLine, vEntryAt.end) ?? vEntry;
    }
    final vOpenedAt = RegExp(
      r'date\s+d.?(?:effet|ouverture|souscription)',
    ).firstMatch(vLine);
    if (vOpenedAt != null) {
      final vDate = _date.firstMatch(vLine.substring(vOpenedAt.end));
      if (vDate != null) {
        vOpened = DateTime(
          int.parse(vDate.group(3)!),
          int.parse(vDate.group(2)!),
          int.parse(vDate.group(1)!),
        );
      }
    }
  }
  final vCosts = LifeInsuranceCosts(
    investedCents: vInvested,
    annualFeeBp: vFee,
    entryFeeBp: vEntry,
    openedOn: vOpened,
  );

  return vCosts.isEmpty ? null : vCosts;
}
