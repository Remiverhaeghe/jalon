/// Remise en page d'un texte PDF lu mot par mot : quand l'extraction « en mise en page » de la
/// bibliothèque échoue, les mots et leurs positions suffisent à retrouver des lignes dont les
/// colonnes (date, libellé, débit, crédit) tombent aux mêmes endroits d'une ligne à l'autre. Pur
/// calcul, sans Flutter.
library;

/// Un mot lu dans un PDF et la place qu'il occupe sur la page (points, origine en haut à gauche).
class PositionedWord {
  const PositionedWord({
    required this.text,
    required this.left,
    required this.right,
    required this.top,
    required this.bottom,
  });

  final String text;
  final double left;
  final double right;
  final double top;
  final double bottom;

  double get middle => (top + bottom) / 2;
}

final _amount = RegExp(r'^[-+]?\d[\d.]*,\d{2}$');

double _median(List<double> pValues) {
  final vSorted = [...pValues]..sort();

  return vSorted[vSorted.length ~/ 2];
}

/// Largeur moyenne d'un caractère, estimée sur les mots d'au moins trois lettres ; 4,5 points à
/// défaut.
double characterWidth(List<PositionedWord> pWords) {
  final vWidths = [
    for (final vWord in pWords)
      if (vWord.text.length >= 3 && vWord.right > vWord.left)
        (vWord.right - vWord.left) / vWord.text.length,
  ];

  return vWidths.isEmpty ? 4.5 : _median(vWidths);
}

/// Texte d'une page : les mots de [pWords] rangés en lignes (même hauteur à peu près), de haut en
/// bas, chaque mot placé à la colonne que sa position donne. Deux mots d'une même ligne sont
/// toujours séparés d'au moins une espace ; un grand vide (colonnes) devient une suite d'espaces.
String layoutFromWords(List<PositionedWord> pWords) {
  final vWords = pWords.where((pWord) => pWord.text.trim().isNotEmpty).toList();
  if (vWords.isEmpty) {
    return '';
  }
  final vWidth = characterWidth(vWords);
  final vHeight = _median([for (final vWord in vWords) vWord.bottom - vWord.top]);
  final vTolerance = (vHeight <= 0 ? 8.0 : vHeight) * 0.5;
  vWords.sort((pA, pB) => pA.middle.compareTo(pB.middle));
  final vRows = <List<PositionedWord>>[];
  for (final vWord in vWords) {
    if (vRows.isNotEmpty && (vWord.middle - vRows.last.first.middle).abs() <= vTolerance) {
      vRows.last.add(vWord);
    } else {
      vRows.add([vWord]);
    }
  }
  final rText = StringBuffer();
  for (final vRow in vRows) {
    vRow.sort((pA, pB) => pA.left.compareTo(pB.left));
    final vLine = StringBuffer();
    for (final vWord in vRow) {
      final vText = vWord.text.trim();
      // Un montant est aligné à droite dans sa colonne : on le place par son bord droit, pour que
      // la fin de la ligne dise de quel côté (débit ou crédit) il se trouve.
      final vColumn = _amount.hasMatch(vText)
          ? (vWord.right / vWidth).round() - vText.length
          : (vWord.left / vWidth).round();
      var vPad = vColumn - vLine.length;
      if (vLine.isNotEmpty && vPad < 1) {
        vPad = 1;
      }
      if (vPad > 0) {
        vLine.write(' ' * vPad);
      }
      vLine.write(vText);
    }
    rText.writeln(vLine.toString().trimRight());
  }

  return rText.toString();
}
