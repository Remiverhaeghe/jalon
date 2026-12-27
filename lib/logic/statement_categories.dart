import 'statement.dart';

/// Famille d'une ligne de relevé, comme dans une application de banque.
enum StatementCategory {
  income,
  housing,
  bills,
  groceries,
  transport,
  health,
  leisure,
  shopping,
  cash,
  savings,

  /// Argent qui passe d'un de ses comptes à un autre : ni revenu ni dépense, hors des budgets.
  transfer,
  fees,
  other,

  /// Six places pour les familles que l'utilisateur crée lui-même (nom et mots-clés).
  custom1,
  custom2,
  custom3,
  custom4,
  custom5,
  custom6;

  /// Vrai pour une famille créée par l'utilisateur.
  bool get isCustom => index >= StatementCategory.custom1.index;
}

/// Mots-clés des familles de l'utilisateur, posés par les réglages ; ils passent avant les mots
/// connus mais après le choix fait pour un commerçant.
abstract final class CustomCategoryRules {
  static List<(StatementCategory, List<String>)> rules = const [];
}

/// Mots (entiers, sans accents) qui rangent un libellé ; le premier groupe qui correspond gagne,
/// d'où l'ordre : le plus précis d'abord.
const _rules = <(StatementCategory, List<String>)>[
  (StatementCategory.cash, ['retrait', 'dab', 'distributeur']),
  (StatementCategory.fees, ['frais', 'commission', 'cotisation carte', 'agios']),
  (StatementCategory.transfer, ['virement interne', 'vir interne', 'transfert', 'virt interne']),
  (StatementCategory.savings, ['livret', 'epargne', 'assurance vie', 'pea', 'liquidite']),
  (StatementCategory.income, ['salaire', 'paie', 'caf', 'france travail', 'pole emploi']),
  (
    StatementCategory.housing,
    [
      'loyer',
      'syndic',
      'taxe fonciere',
      'pret immobilier',
      'credit immobilier',
      'ech pret',
      'habitat',
    ],
  ),
  (
    StatementCategory.health,
    ['pharmacie', 'medecin', 'docteur', 'dentiste', 'mutuelle', 'cpam', 'hopital', 'optique'],
  ),
  (
    StatementCategory.bills,
    [
      'edf',
      'engie',
      'gaz',
      'gas',
      'totalenergies',
      'veolia',
      'eau',
      'orange',
      'sfr',
      'free',
      'bouygues',
      'assurance',
      'maif',
      'macif',
      'axa',
      'impot',
      'impots',
      'dgfip',
      'tresor public',
    ],
  ),
  (
    StatementCategory.groceries,
    [
      'carrefour',
      'leclerc',
      'auchan',
      'lidl',
      'intermarche',
      'monoprix',
      'aldi',
      'super u',
      'casino',
      'biocoop',
      'picard',
      'boulangerie',
    ],
  ),
  (
    StatementCategory.transport,
    [
      'sncf',
      'ratp',
      'navigo',
      'uber',
      'total',
      'shell',
      'esso',
      'carburant',
      'peage',
      'autoroute',
      'parking',
      'blablacar',
    ],
  ),
  (
    StatementCategory.leisure,
    [
      'netflix',
      'spotify',
      'disney',
      'canal',
      'deezer',
      'amazon prime',
      'cinema',
      'restaurant',
      'resto',
      'mcdonald',
      'steam',
      'playstation',
      'fnac',
      'cultura',
      'hotel',
      'airbnb',
      'booking',
      'bar',
      'cafe',
    ],
  ),
  (
    StatementCategory.shopping,
    [
      'amazon',
      'zalando',
      'decathlon',
      'ikea',
      'leroy merlin',
      'castorama',
      'vinted',
      'darty',
      'boulanger',
      'kiabi',
    ],
  ),
];

/// Famille d'une ligne. Un choix de l'utilisateur ([pOverrides], par clé de commerçant) passe
/// avant les mots connus ; sans correspondance, une entrée d'argent est un revenu et une dépense
/// reste « autre ».
StatementCategory categorize(
  String pLabel,
  int pCents, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vChosen = pOverrides[merchantKey(pLabel)];
  if (vChosen != null) {
    return vChosen;
  }
  final vText = ' ${normalizeLabel(pLabel)} ';
  for (final (vCategory, vWords) in CustomCategoryRules.rules) {
    if (vWords.any((pWord) => vText.contains(' $pWord '))) {
      return vCategory;
    }
  }
  for (final (vCategory, vWords) in _rules) {
    if (vCategory == StatementCategory.income && pCents <= 0) {
      continue;
    }
    if (vWords.any((pWord) => vText.contains(' $pWord '))) {
      return vCategory;
    }
  }

  return pCents > 0 ? StatementCategory.income : StatementCategory.other;
}

/// Total des dépenses (en centimes positifs) par famille, entrées d'argent exclues.
Map<StatementCategory, int> spendingByCategory(
  Iterable<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final rTotals = <StatementCategory, int>{};
  for (final vLine in pLines) {
    if (vLine.cents >= 0) {
      continue;
    }
    final vCategory = categorize(vLine.label, vLine.cents, pOverrides: pOverrides);
    rTotals[vCategory] = (rTotals[vCategory] ?? 0) - vLine.cents;
  }

  return rTotals;
}

/// Total des entrées d'argent, en centimes. Une reprise d'épargne (livret, assurance vie) n'est pas
/// un revenu : elle reste à soi.
int incomeCents(
  Iterable<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  var rTotal = 0;
  for (final vLine in pLines) {
    if (vLine.cents > 0 &&
        categorize(vLine.label, vLine.cents, pOverrides: pOverrides) != StatementCategory.savings) {
      rTotal += vLine.cents;
    }
  }

  return rTotal;
}
