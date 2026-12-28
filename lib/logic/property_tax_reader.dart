/// Lecture d'un avis de taxe foncière : la somme à payer, la date limite et l'année. Aucun nom,
/// adresse ni numéro fiscal n'est gardé.
library;

import 'euro_amount.dart';
import 'tax_notice.dart';

typedef PropertyTaxBill = ({int cents, DateTime? due, int? year});

final _amount = RegExp(r'(\d[\d .,\u00a0]*,\d{2})\s*€');
final _due = RegExp(r'date limite de paiement\s*:?\s*(\d{2})/(\d{2})/(\d{4})');
final _year = RegExp(r'(?:taux sont les suivantes pour|foncieres?)\s*(20\d{2})');

/// La somme à payer d'un avis de taxe foncière ; null quand le texte n'est pas un avis de taxe
/// foncière ou que la somme n'est pas lue.
PropertyTaxBill? readPropertyTaxBill(String pText) {
  final vText = foldKeepingLayout(pText);
  if (!vText.contains('taxe fonciere') && !vText.contains('taxes foncieres')) {
    return null;
  }
  final vLines = vText.split('\n');
  final vAt = vLines.indexWhere((pLine) => pLine.contains('somme a payer'));
  if (vAt < 0) {
    return null;
  }
  int? vCents;
  for (var vIndex = vAt; vIndex < vLines.length && vIndex <= vAt + 4; vIndex++) {
    final vFound = _amount.firstMatch(vLines[vIndex])?.group(1);
    vCents = vFound == null ? null : parseEuroCents(vFound);
    if (vCents != null) {
      break;
    }
  }
  if (vCents == null) {
    return null;
  }
  final vDue = _due.firstMatch(vText);
  final vYear = _year.firstMatch(vText)?.group(1);

  return (
    cents: vCents,
    due: vDue == null
        ? null
        : DateTime(int.parse(vDue.group(3)!), int.parse(vDue.group(2)!), int.parse(vDue.group(1)!)),
    year: vYear == null ? null : int.parse(vYear),
  );
}
