/// Lecture d'une offre ou d'un contrat de prêt : le capital emprunté (pour retrouver le crédit), les
/// frais de dossier et la date de fin de l'assurance emprunteur. Aucun numéro de prêt, de compte ni
/// nom n'est gardé.
library;

import 'euro_amount.dart';
import 'tax_notice.dart';

typedef LoanContract = ({int? principalCents, int? fileFeesCents, DateTime? insuranceEnd});

final _principal = RegExp(
  r'(?:montant\s+(?:du\s+pret|emprunte)|capital\s+emprunte)[^0-9]{0,40}(\d[\d .]*(?:,\d{2})?)\s*(?:€|euros?)',
);
final _fileFees = RegExp(
  r'frais\s+de\s+(?:dossier|mise\s+en\s+place)[^0-9]{0,40}(\d[\d .]*(?:,\d{2})?)\s*(?:€|euros?)',
);
final _insuranceEnd = RegExp(
  r"assurance[^\n]{0,120}?(?:jusqu'au|jusqu au|prend\s+fin\s+le|echeance\s+le|au)\s*:?\s*(\d{2})/(\d{2})/(\d{4})",
);

/// Ce que dit l'offre ou le contrat de prêt de [pText] ; null quand le texte n'en est pas un ou
/// qu'aucune des trois valeurs ne se lit.
LoanContract? readLoanContract(String pText) {
  final vFolded = foldKeepingLayout(pText);
  if (!RegExp(r'(?:offre|contrat)\s+de\s+pret').hasMatch(vFolded)) {
    return null;
  }
  int? cents(RegExp pPattern) {
    final vMatch = pPattern.firstMatch(vFolded);

    return vMatch == null ? null : parseEuroCents(vMatch.group(1)!);
  }

  DateTime? vEnd;
  if (_insuranceEnd.firstMatch(vFolded) case final RegExpMatch vMatch) {
    final vDate = DateTime(
      int.parse(vMatch.group(3)!),
      int.parse(vMatch.group(2)!),
      int.parse(vMatch.group(1)!),
    );
    vEnd = vDate.month == int.parse(vMatch.group(2)!) ? vDate : null;
  }
  final vResult = (
    principalCents: cents(_principal),
    fileFeesCents: cents(_fileFees),
    insuranceEnd: vEnd,
  );

  return vResult.fileFeesCents == null && vResult.insuranceEnd == null ? null : vResult;
}
