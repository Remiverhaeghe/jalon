import 'paper_reader.dart' show plainText;

/// Ce qu'on a lu sur le courrier d'un chèque énergie : le montant de l'aide, en centimes.
class EnergyChequeReading {
  const EnergyChequeReading({required this.amountCents, this.deadline});

  final int amountCents;

  /// Dernier jour d'utilisation annoncé par le courrier ; null quand il n'en donne pas.
  final DateTime? deadline;
}

const _monthNumbers = {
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

final _deadlineWords = RegExp(
  r'(?:jusqu au?|avant le|date limite(?: d utilisation)?(?: est)?(?: fixee)?(?: au)?|limite de validite)'
  r'\s*:?\s*(?:le\s+)?(?:(\d{1,2})\s+([a-z]+)\s+(\d{4})|(\d{1,2})/(\d{1,2})/(\d{4}))',
);

DateTime? _deadlineIn(String pText) {
  for (final vMatch in _deadlineWords.allMatches(pText)) {
    final vDay = int.parse(vMatch.group(1) ?? vMatch.group(4)!);
    final vMonth = vMatch.group(2) != null
        ? _monthNumbers[vMatch.group(2)]
        : int.parse(vMatch.group(5)!);
    final vYear = int.parse(vMatch.group(3) ?? vMatch.group(6)!);
    if (vMonth != null && vDay >= 1 && vDay <= 31 && vYear >= 2000) {
      return DateTime(vYear, vMonth, vDay);
    }
  }

  return null;
}

final _amountSentence = RegExp(
  r'(?:montant\s+(?:s\s*eleve\s+a|de|est\s+de|total\s*:?)|d\s+un\s+montant\s*:?)'
  r'\s+(\d{1,3}(?:[  .]\d{3})*|\d+)(?:,(\d{2}))?\s*(?:€|euros?)',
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

  return vCents >= 100 && vCents <= 100000
      ? EnergyChequeReading(amountCents: vCents, deadline: _deadlineIn(vText))
      : null;
}
