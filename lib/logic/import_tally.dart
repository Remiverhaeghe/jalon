/// Le bilan d'un import de relevés : combien ont été lus, combien n'apportaient rien de neuf
/// (doublons) et combien n'ont pas pu être lus.
class ImportTally {
  int read = 0;
  int duplicates = 0;
  int ignored = 0;

  int get total => read + duplicates + ignored;

  /// Note un fichier d'après ce qui a changé en le lisant : un fichier illisible n'ajoute aucun
  /// relevé ; un relevé sans aucune ligne nouvelle est un doublon.
  void note({
    required int sourcesBefore,
    required int sourcesAfter,
    required int linesBefore,
    required int linesAfter,
  }) {
    if (sourcesAfter <= sourcesBefore) {
      ignored++;
    } else if (linesAfter <= linesBefore) {
      duplicates++;
    } else {
      read++;
    }
  }
}
