/// Lecture du taux de prélèvement à la source sur le texte reconnu d'un avis d'impôt ou d'une
/// attestation de taux : un pourcentage proposé, à vérifier avant d'enregistrer.
library;

const _maxRate = 45.0;

String _fold(String pText) => pText
    .toLowerCase()
    .replaceAll(RegExp('[éèêë]'), 'e')
    .replaceAll(RegExp('[àâä]'), 'a')
    .replaceAll(RegExp('[îï]'), 'i')
    .replaceAll(RegExp('[ôö]'), 'o')
    .replaceAll(RegExp('[ùûü]'), 'u')
    .replaceAll('\u00a0', ' ');

/// Le taux (en pourcent) écrit après « taux de prélèvement », « taux personnalisé » ou « taux du
/// foyer » ; null quand rien de sûr n'est lu ou que la valeur sort de 0 à 45 %.
double? readTaxRate(String pText) {
  final vMatch = RegExp(
    r'taux\s+(?:de\s+prelevement|personnalise|du\s+foyer|individualise|neutre)[^0-9]{0,60}?(\d{1,2}(?:[.,]\d{1,2})?)\s*%',
  ).firstMatch(_fold(pText));
  if (vMatch == null) {
    return null;
  }
  final vRate = double.tryParse(vMatch.group(1)!.replaceAll(',', '.'));

  return vRate == null || vRate < 0 || vRate > _maxRate ? null : vRate;
}
