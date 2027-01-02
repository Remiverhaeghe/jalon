import 'paper_reader.dart' show plainText;

/// Ce qu'on a lu sur une estimation de retraite : la pension mensuelle et l'année de départ ;
/// chaque champ reste vide quand rien de sûr n'a été trouvé.
class PensionReading {
  const PensionReading({this.monthlyCents, this.departYear, this.quarters});

  final int? monthlyCents;
  final int? departYear;

  /// Trimestres validés, lus sur un relevé de carrière (le total, le plus grand nombre cité).
  final int? quarters;

  bool get isEmpty => monthlyCents == null && departYear == null && quarters == null;
}

final _amount = RegExp(r'(\d{1,3}(?:[  .]\d{3})+|\d+)(?:,(\d{2}))?\s*(?:€|eur)');
final _count = RegExp(r'(?<![\d,.])(\d{1,3})(?![\d,.])');
final _year = RegExp(r'\b(20[3-5]\d)\b');

/// Pension mensuelle plausible : de 200 € à 8 000 € par mois.
const _minCents = 20000;
const _maxCents = 800000;

int? _centsIn(String pLine) {
  for (final vMatch in _amount.allMatches(pLine)) {
    final vEuros = int.parse(vMatch.group(1)!.replaceAll(RegExp(r'[  .]'), ''));
    final vCents = vEuros * 100 + int.parse(vMatch.group(2) ?? '0');
    if (vCents >= _minCents && vCents <= _maxCents) {
      return vCents;
    }
  }

  return null;
}

/// Lit une estimation de retraite : la première pension mensuelle annoncée (une ligne qui parle de
/// retraite ou de pension « par mois » ou « mensuel », avec son montant sur la ligne ou la suivante)
/// et l'année de départ citée avec le mot « départ ».
PensionReading readPension(String pText) {
  final vLines = [for (final vLine in pText.split('\n')) plainText(vLine)];
  int? rMonthly;
  int? rYear;
  int? rQuarters;
  for (var vAt = 0; vAt < vLines.length; vAt++) {
    final vLine = vLines[vAt];
    final vAbout =
        (vLine.contains('mensuel') || vLine.contains('par mois')) &&
        (vLine.contains('retraite') || vLine.contains('pension') || vLine.contains('estim'));
    if (rMonthly == null && vAbout) {
      rMonthly = _centsIn(vLine) ?? (vAt + 1 < vLines.length ? _centsIn(vLines[vAt + 1]) : null);
    }
    if (vLine.contains('trimestre') && (vLine.contains('valide') || vLine.contains('total'))) {
      for (final vMatch in _count.allMatches(vLine)) {
        final vCount = int.parse(vMatch.group(1)!);
        if (vCount >= 1 && vCount <= 200 && (rQuarters == null || vCount > rQuarters)) {
          rQuarters = vCount;
        }
      }
    }
    if (rYear == null && (vLine.contains('depart') || vLine.contains('partir'))) {
      final vMatch = _year.firstMatch(vLine);
      if (vMatch != null) {
        rYear = int.parse(vMatch.group(1)!);
      }
    }
  }

  return PensionReading(monthlyCents: rMonthly, departYear: rYear, quarters: rQuarters);
}
