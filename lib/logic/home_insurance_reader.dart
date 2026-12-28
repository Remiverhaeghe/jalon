/// Lecture des conditions particulières d'un contrat d'assurance habitation : la cotisation annuelle,
/// le jour et le mois de l'échéance annuelle. Aucun nom, adresse, numéro de contrat ni compte n'est
/// gardé.
library;

import 'euro_amount.dart';
import 'tax_notice.dart';

/// [annualCents] : cotisation annuelle toute taxe comprise ; [month] et [day] : échéance annuelle.
typedef HomeInsurance = ({int annualCents, int month, int day});

const _months = {
  'janvier': 1,
  'fevrier': 2,
  'mars': 3,
  'avril': 4,
  'mai': 5,
  'juin': 6,
  'juillet': 7,
  'aout': 8,
  'septembre': 9,
  'octobre': 10,
  'novembre': 11,
  'decembre': 12,
};

final _due = RegExp(
  r"date d.echeance annuelle\s*:?\s*(\d{1,2})(?:er)?\s+(janvier|fevrier|mars|avril|mai|juin|juillet|aout|septembre|octobre|novembre|decembre)",
);
final _total = RegExp(r'total annuel[^\d\n]*(\d[\d .\u00a0]*,\d{2})');

/// Les conditions particulières d'une assurance habitation lues dans [pText] ; null quand le texte
/// n'en est pas ou que la cotisation ou l'échéance ne se lisent pas.
HomeInsurance? readHomeInsurance(String pText) {
  final vText = foldKeepingLayout(pText);
  if (!vText.contains('contrat habitation') || !vText.contains('conditions particulieres')) {
    return null;
  }
  final vDue = _due.firstMatch(vText);
  final vTotal = _total.firstMatch(vText)?.group(1);
  final vCents = vTotal == null ? null : parseEuroCents(vTotal);
  if (vDue == null || vCents == null || vCents <= 0) {
    return null;
  }

  return (
    annualCents: vCents,
    month: _months[vDue.group(2)!]!,
    day: int.parse(vDue.group(1)!),
  );
}
