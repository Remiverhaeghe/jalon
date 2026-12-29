/// Lecture d'une facture à partir du texte reconnu sur sa photo : date, montant et fournisseur
/// probables. Ce ne sont que des propositions, à valider par l'utilisateur.
library;

/// Ce qu'on a cru lire sur la facture ; chaque champ reste vide quand rien de sûr n'a été trouvé.
class InvoiceGuess {
  const InvoiceGuess({this.date, this.amountCents, this.vendor});

  final DateTime? date;
  final int? amountCents;
  final String? vendor;

  bool get isEmpty => date == null && amountCents == null && vendor == null;
}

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

/// Mots qui annoncent le total, du plus sûr au moins sûr.
const _totalWords = [
  'net a payer',
  'total ttc',
  'montant ttc',
  'total a payer',
  'total',
  'montant',
];

/// Mots d'une ligne de date qui n'est pas celle de la facture : l'échéance, le délai de paiement.
const _dueWords = ['echeance', 'avant le', 'limite', 'au plus tard', 'prelevement'];

/// Mots d'une ligne qui donne la date de la facture.
const _issuedWords = ['date', 'facture du', 'emis', 'emise', 'edite', 'le '];

/// Début de ligne qui ne peut pas être un nom de fournisseur.
final _notVendor = RegExp(
  r'\b(facture|invoice|devis|ticket|recu|tel|siret|siren|tva|page|client)\b|www\.|http|@|^date|^n[°º]|^\d',
);

final _amount = RegExp(r'(\d[\d . ]*\d|\d)[,.](\d{2})(?!\d)');
final _numericDate = RegExp(r'(?<!\d)(\d{1,2})[/.\-](\d{1,2})[/.\-](\d{4}|\d{2})(?!\d)');
final _wordDate = RegExp(
  r'(?<!\d)(\d{1,2})(?:er)? (janvier|fevrier|mars|avril|mai|juin|juillet|aout|septembre|octobre|novembre|decembre) (\d{4})(?!\d)',
);

/// Texte sans accents ni majuscules, pour comparer sans se soucier de la façon dont il est écrit.
String plain(String pText) {
  const vFrom = 'àâäáãçéèêëíîïìñóôöòõúùûüýÿ';
  const vTo = 'aaaaaceeeeiiiinooooouuuuyy';
  var rText = pText.toLowerCase().replaceAll('œ', 'oe');
  for (var vAt = 0; vAt < vFrom.length; vAt++) {
    rText = rText.replaceAll(vFrom[vAt], vTo[vAt]);
  }

  return rText;
}

/// Montants d'une ligne, en centimes, dans l'ordre où ils s'y trouvent.
List<int> _amountsOf(String pLine) {
  final rAmounts = <int>[];
  for (final vMatch in _amount.allMatches(pLine)) {
    final vInt = int.tryParse(vMatch.group(1)!.replaceAll(RegExp(r'[ . ]'), ''));
    final vCents = int.tryParse(vMatch.group(2)!);
    if (vInt != null && vCents != null) {
      final vTotal = vInt * 100 + vCents;
      if (vTotal > 0 && vTotal < 100000000) {
        rAmounts.add(vTotal);
      }
    }
  }

  return rAmounts;
}

/// Montant du total : celui de la ligne « net à payer » ou « total TTC » (ou de la suivante quand
/// le chiffre est à la ligne), sinon le plus grand montant écrit avec un signe d'euro.
int? _total(List<String> pLines) {
  for (final vWord in _totalWords) {
    int? rFound;
    for (var vAt = 0; vAt < pLines.length; vAt++) {
      final vLine = plain(pLines[vAt]);
      if (!vLine.contains(vWord)) {
        continue;
      }
      var vAmounts = _amountsOf(pLines[vAt]);
      if (vAmounts.isEmpty && vAt + 1 < pLines.length) {
        vAmounts = _amountsOf(pLines[vAt + 1]);
      }
      if (vAmounts.isNotEmpty) {
        rFound = vAmounts.last;
      }
    }
    if (rFound != null) {
      return rFound;
    }
  }
  int? rBest;
  for (final vLine in pLines) {
    final vPlain = plain(vLine);
    if (!vPlain.contains('€') && !vPlain.contains('eur')) {
      continue;
    }
    for (final vAmount in _amountsOf(vLine)) {
      if (rBest == null || vAmount > rBest) {
        rBest = vAmount;
      }
    }
  }

  return rBest;
}

DateTime? _validDate(int pDay, int pMonth, int pYear, DateTime pNow) {
  final vYear = pYear < 100 ? 2000 + pYear : pYear;
  final vDate = DateTime(vYear, pMonth, pDay);
  final vSane =
      vDate.year == vYear &&
      vDate.month == pMonth &&
      vDate.day == pDay &&
      vYear >= 2000 &&
      !vDate.isAfter(DateTime(pNow.year + 1, pNow.month, pNow.day));

  return vSane ? vDate : null;
}

/// Date de la facture : celle d'une ligne « date » ou « facture du », sinon la première qui n'est
/// pas une échéance.
DateTime? _issued(List<String> pLines, DateTime pNow) {
  DateTime? rBest;
  var vBestScore = 3;
  for (final vLine in pLines) {
    final vPlain = plain(vLine);
    final vScore = _dueWords.any(vPlain.contains) ? 2 : (_issuedWords.any(vPlain.contains) ? 0 : 1);
    final vDates = <DateTime>[
      for (final vMatch in _numericDate.allMatches(vPlain))
        ?_validDate(
          int.parse(vMatch.group(1)!),
          int.parse(vMatch.group(2)!),
          int.parse(vMatch.group(3)!),
          pNow,
        ),
      for (final vMatch in _wordDate.allMatches(vPlain))
        ?_validDate(
          int.parse(vMatch.group(1)!),
          _months[vMatch.group(2)!]!,
          int.parse(vMatch.group(3)!),
          pNow,
        ),
    ];
    if (vDates.isNotEmpty && vScore < vBestScore) {
      vBestScore = vScore;
      rBest = vDates.first;
    }
  }

  return rBest;
}

/// Forme juridique qui suit le nom d'une société sur la ligne d'adresse de l'expéditeur.
final _legalForm = RegExp(
  r'^[^,;]{2,40}?\b(gmbh|sarl|sasu|sas|s\.a\.|ltd|inc|ag|bv|nv|srl|spa|sl)\b',
);

/// Fournisseur probable : le nom suivi d'une forme juridique en tête de facture (« Exemple GmbH,
/// adresse… »), sinon la première ligne d'en-tête qui ressemble à un nom.
String? _vendor(List<String> pLines) {
  for (final vLine in pLines.take(6)) {
    final vMatch = _legalForm.firstMatch(plain(vLine.trim()));
    if (vMatch != null) {
      return vLine.trim().substring(0, vMatch.end);
    }
  }
  for (final vLine in pLines.take(12)) {
    final vText = vLine.trim();
    final vLetters = RegExp(r'[A-Za-zÀ-ÿ]').allMatches(vText).length;
    if (vText.length >= 3 &&
        vText.length <= 40 &&
        vLetters >= 3 &&
        !_notVendor.hasMatch(plain(vText))) {
      return vText;
    }
  }

  return null;
}

/// Date, montant et fournisseur probables d'après le texte d'une facture ; [pNow] borne les dates
/// plausibles.
InvoiceGuess readInvoice(String pText, DateTime pNow) {
  final vLines = pText.split(RegExp(r'[\r\n]+')).where((pLine) => pLine.trim().isNotEmpty).toList();

  return InvoiceGuess(
    date: _issued(vLines, pNow),
    amountCents: _total(vLines),
    vendor: _vendor(vLines),
  );
}
