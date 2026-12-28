/// Lecture d'un relevé annuel d'assurance vie : la valeur de l'épargne et sa date. Aucun numéro de
/// contrat ni nom n'est gardé.
library;

import 'euro_amount.dart';
import 'tax_notice.dart';

typedef LifeInsuranceSheet = ({int cents, DateTime? asOf});

final _valueLine = RegExp(r'valeur de votre epargne au\s*(\d{2})/(\d{2})/(\d{4})\s*(.*)');
final _euros = RegExp(r'(\d[\d .,\u00a0]*?)\s*(?:€|eur)');

/// La valeur de l'épargne au jour du relevé (la ligne « valeur de votre épargne au … », pas le
/// « rappel » de l'an dernier) ; null quand elle n'est pas lue.
LifeInsuranceSheet? readLifeInsurance(String pText) {
  LifeInsuranceSheet? rBest;
  for (final vLine in foldKeepingLayout(pText).split('\n')) {
    if (vLine.contains('rappel')) {
      continue;
    }
    final vMatch = _valueLine.firstMatch(vLine);
    final vAmount = vMatch == null ? null : _euros.firstMatch(vMatch.group(4)!)?.group(1);
    final vCents = vAmount == null ? null : parseEuroCents(vAmount);
    if (vMatch == null || vCents == null) {
      continue;
    }
    final vDate = DateTime(
      int.parse(vMatch.group(3)!),
      int.parse(vMatch.group(2)!),
      int.parse(vMatch.group(1)!),
    );
    if (rBest == null || (rBest.asOf != null && vDate.isAfter(rBest.asOf!))) {
      rBest = (cents: vCents, asOf: vDate);
    }
  }

  return rBest;
}
