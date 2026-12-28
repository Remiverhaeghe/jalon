/// Lecture du solde d'un avis d'impôt sur le revenu : une somme remboursée (avec le jour du
/// virement) ou une somme à payer (avec sa date limite). Aucun nom, adresse ni numéro fiscal n'est
/// gardé.
library;

import 'euro_amount.dart';
import 'tax_notice.dart';

/// [refund] : somme remboursée ; sinon somme à payer. [date] : jour du virement ou date limite.
typedef IncomeTaxSettlement = ({int cents, bool refund, DateTime? date, int? year});

final _amount = RegExp(r'(\d[\d .,\u00a0]*,\d{2})\s*€');
final _refundDate = RegExp(r'rembourse par virement le\s*(\d{2})/(\d{2})/(\d{4})');
final _dueDate = RegExp(
  r'(?:date limite de paiement|avant le|au plus tard le)\s*:?\s*(\d{2})/(\d{2})/(\d{4})',
);
final _year = RegExp(r'sur les revenus de\s*(20\d{2})');

/// Le solde d'un avis d'impôt sur le revenu ; null quand le texte n'en est pas un, qu'il s'agit
/// d'une taxe foncière ou que la somme n'est pas lue.
IncomeTaxSettlement? readIncomeTaxSettlement(String pText) {
  final vText = foldKeepingLayout(pText);
  if (!vText.contains('revenus de') || vText.contains('taxe fonciere')) {
    return null;
  }
  final vLines = vText.split('\n');
  var vAt = vLines.indexWhere((pLine) => pLine.contains('somme qui vous est remboursee'));
  final vRefund = vAt >= 0;
  if (!vRefund) {
    vAt = vLines.indexWhere((pLine) => pLine.contains('somme a payer'));
  }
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
  if (vCents == null || vCents <= 0) {
    return null;
  }
  final vDate = (vRefund ? _refundDate : _dueDate).firstMatch(vText);
  final vYear = _year.firstMatch(vText)?.group(1);

  return (
    cents: vCents,
    refund: vRefund,
    date: vDate == null
        ? null
        : DateTime(
            int.parse(vDate.group(3)!),
            int.parse(vDate.group(2)!),
            int.parse(vDate.group(1)!),
          ),
    year: vYear == null ? null : int.parse(vYear),
  );
}
