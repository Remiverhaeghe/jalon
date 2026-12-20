/// Lecture du taux de prélèvement, du revenu fiscal de référence et du nombre de parts sur le texte
/// reconnu d'un avis d'impôt ou d'une attestation de taux : des valeurs proposées, à vérifier avant
/// d'enregistrer.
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

/// Ce qu'on lit sur un avis d'impôt : chaque valeur est nulle quand rien de sûr n'est lu.
typedef TaxNoticeFigures = ({double? rate, int? incomeCents, double? parts});

const _maxParts = 20.0;

/// Le revenu fiscal de référence en centimes, écrit après « revenu fiscal de référence » ; null sans
/// montant lisible.
int? readReferenceIncome(String pText) {
  final vMatch = RegExp(
    r'revenu\s+fiscal\s+de\s+reference[^0-9]{0,40}?(\d{1,3}(?:[ .]\d{3})+|\d+)(?:,(\d{1,2}))?\s*(?:€|eur)?',
  ).firstMatch(_fold(pText));
  if (vMatch == null) {
    return null;
  }
  final vEuros = int.tryParse(vMatch.group(1)!.replaceAll(RegExp(r'[ .]'), ''));
  if (vEuros == null || vEuros <= 0) {
    return null;
  }
  final vCents = int.tryParse((vMatch.group(2) ?? '').padRight(2, '0')) ?? 0;

  return vEuros * 100 + vCents;
}

/// Le nombre de parts écrit après « nombre de parts » ou « parts de quotient familial » ; null
/// quand rien de sûr n'est lu ou que la valeur sort de 1 à 20.
double? readParts(String pText) {
  final vMatch = RegExp(
    r'(?:nombre\s+de\s+parts|parts?\s+de\s+quotient)[^0-9]{0,30}?(\d{1,2}(?:[.,]\d{1,2})?)',
  ).firstMatch(_fold(pText));
  if (vMatch == null) {
    return null;
  }
  final vParts = double.tryParse(vMatch.group(1)!.replaceAll(',', '.'));

  return vParts == null || vParts < 1 || vParts > _maxParts ? null : vParts;
}

/// Tout ce qu'on sait lire de [pText] : taux, revenu fiscal de référence et parts.
TaxNoticeFigures readTaxNotice(String pText) => (
  rate: readTaxRate(pText),
  incomeCents: readReferenceIncome(pText),
  parts: readParts(pText),
);
