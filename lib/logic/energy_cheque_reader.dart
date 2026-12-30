import 'paper_reader.dart' show plainText;

/// Ce qu'on a lu sur le courrier d'un chèque énergie : le montant de l'aide, en centimes.
class EnergyChequeReading {
  const EnergyChequeReading({required this.amountCents});

  final int amountCents;
}

final _amountSentence = RegExp(
  r'montant\s+s\s*eleve\s+a\s+(\d{1,3}(?:[  .]\d{3})*|\d+)(?:,(\d{2}))?\s*(?:€|euros?)',
);

/// Lit le montant annoncé (« son montant s'élève à 194 euros ») ; null quand la phrase manque ou
/// que le montant sort de 1 € à 1 000 €.
EnergyChequeReading? readEnergyCheque(String pText) {
  final vText = plainText(pText).replaceAll(RegExp(r"['’]"), ' ');
  final vMatch = _amountSentence.firstMatch(vText);
  if (vMatch == null) {
    return null;
  }
  final vEuros = int.parse(vMatch.group(1)!.replaceAll(RegExp(r'[  .]'), ''));
  final vCents = vEuros * 100 + int.parse(vMatch.group(2) ?? '0');

  return vCents >= 100 && vCents <= 100000 ? EnergyChequeReading(amountCents: vCents) : null;
}
