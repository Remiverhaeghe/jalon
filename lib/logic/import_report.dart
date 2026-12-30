/// Le bilan d'un import par lot : combien de papiers rangés, dont combien sans texte lu (photo
/// illisible) et combien dont la sorte n'a pas été reconnue. Jamais de contenu, seulement des nombres.
library;

class ImportReport {
  const ImportReport({required this.filed, required this.unreadable, required this.unknown});

  final int filed;

  /// Papiers rangés dont aucun texte n'a pu être lu.
  final int unreadable;

  /// Papiers rangés dont la sorte reste « autre » faute d'avoir été reconnue.
  final int unknown;

  /// Vrai quand tout a été lu et reconnu : rien à signaler.
  bool get clean => unreadable == 0 && unknown == 0;
}

/// Bilan de [pFiled] papiers : pour chacun, si son texte a été lu et si sa sorte a été reconnue.
/// Un papier sans texte compte comme illisible, pas aussi comme sorte inconnue.
ImportReport importReport(List<({bool textFound, bool kindKnown})> pFiled) => ImportReport(
  filed: pFiled.length,
  unreadable: pFiled.where((pOne) => !pOne.textFound).length,
  unknown: pFiled.where((pOne) => pOne.textFound && !pOne.kindKnown).length,
);
