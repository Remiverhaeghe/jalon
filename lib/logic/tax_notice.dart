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

/// Le texte sans accents ni majuscules, colonnes conservées : chaque caractère garde sa place, pour
/// qu'une lecture par position (bulletin de paie) reste juste.
String foldKeepingLayout(String pText) => _fold(pText);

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
    '${_label(r'revenu\s+fiscal\s+de\s+reference')}$_amount',
  ).firstMatch(_fold(pText));
  final vCents = _cents(vMatch);

  return vCents == null || vCents <= 0 ? null : vCents;
}

/// Après un libellé : le renvoi de bas de page que l'avis imprime avant les points de conduite
/// (« Revenu fiscal de référence 12 ........ 45230 »), puis le texte jusqu'au montant.
String _label(String pLabel) => '$pLabel(?:\\s*\\d{1,2}(?=\\s*\\.{3,}))?[^0-9]{0,60}?';

/// Un montant en euros, avec ses milliers et ses centimes éventuels.
const _amount = r'(\d{1,3}(?:[ .]\d{3})+|\d+)(?:,(\d{1,2}))?';

int? _cents(RegExpMatch? pMatch) {
  if (pMatch == null) {
    return null;
  }
  final vEuros = int.tryParse(pMatch.group(1)!.replaceAll(RegExp(r'[ .]'), ''));
  if (vEuros == null) {
    return null;
  }
  final vCents = int.tryParse((pMatch.group(2) ?? '').padRight(2, '0')) ?? 0;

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
TaxNoticeFigures readTaxNotice(String pText) =>
    (rate: readTaxRate(pText), incomeCents: readReferenceIncome(pText), parts: readParts(pText));

/// Ce que dit un avis d'impôt sur le revenu : chaque valeur est nulle quand rien de sûr n'est lu.
/// [year] est l'année des revenus, pas celle de l'avis.
typedef TaxSheet = ({
  int? year,
  int? referenceIncomeCents,
  int? taxableIncomeCents,
  int? netTaxCents,
});

/// Le revenu qui entre dans le suivi des avis : le revenu imposable, à défaut le revenu fiscal de
/// référence.
int? taxSheetIncome(TaxSheet pSheet) => pSheet.taxableIncomeCents ?? pSheet.referenceIncomeCents;

/// Vrai quand rien n'a été lu.
bool taxSheetIsEmpty(TaxSheet pSheet) =>
    pSheet.year == null &&
    pSheet.referenceIncomeCents == null &&
    pSheet.taxableIncomeCents == null &&
    pSheet.netTaxCents == null;

/// Année des revenus : l'année la plus citée après « revenus de ».
int? readTaxYear(String pText) {
  final vCounts = <int, int>{};
  for (final vMatch in RegExp(r'revenus\s+de\s+(20\d{2})\b').allMatches(_fold(pText))) {
    final vYear = int.parse(vMatch.group(1)!);
    vCounts[vYear] = (vCounts[vYear] ?? 0) + 1;
  }
  if (vCounts.isEmpty) {
    return null;
  }
  final vSorted = vCounts.entries.toList()
    ..sort((pA, pB) => pB.value != pA.value ? pB.value - pA.value : pB.key - pA.key);

  return vSorted.first.key;
}

/// Un montant écrit après [pLabel], en centimes, ou null. Zéro est une valeur lisible (« rien à
/// payer »).
int? _amountAfter(String pText, String pLabel) =>
    _cents(RegExp('${_label(pLabel)}$_amount').firstMatch(_fold(pText)));

/// Tout ce qu'on sait lire d'un avis d'impôt : année des revenus, revenu fiscal de référence,
/// revenu imposable et impôt sur le revenu net.
TaxSheet readTaxSheet(String pText) => (
  year: readTaxYear(pText),
  referenceIncomeCents: readReferenceIncome(pText),
  taxableIncomeCents: _amountAfter(pText, r'revenu\s+imposable'),
  netTaxCents: _amountAfter(pText, r'total\s+de\s+l.impot\s+sur\s+le\s+revenu\s+net'),
);
