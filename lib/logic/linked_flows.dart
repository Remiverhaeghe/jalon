/// Liens entre un papier et le compte : le salaire d'un bulletin, le loyer d'une quittance ou le
/// prélèvement d'un impôt se retrouvent dans les lignes des relevés. Une ligne ne se lit que par son
/// libellé, son sens et sa date ; rien n'est gardé hors de l'écran.
library;

import 'statement.dart';

/// Ce qui a été retrouvé dans les relevés : le jour et le montant (en centimes, toujours positif).
typedef LinkedFlow = ({DateTime date, int cents});

/// Mots d'un virement de salaire.
const salaryWords = ['salaire', 'paie', 'remuneration', 'traitement'];

/// Mots d'un loyer reçu.
const rentWords = ['loyer', 'locataire', 'quittance'];

/// Mots d'un paiement d'impôt.
const taxWords = ['dgfip', 'impot', 'tresor public', 'finances publiques', 'taxe fonciere'];

/// La ligne de [pLines] qui porte l'un des [pWords], dans le sens voulu ([pIncoming] : argent reçu),
/// entre le début de [pPeriod] et la fin du mois suivant ; la plus forte somme quand il y en a
/// plusieurs. Null quand rien ne correspond.
LinkedFlow? findLinkedFlow(
  List<StatementLine> pLines,
  DateTime pPeriod,
  List<String> pWords, {
  required bool pIncoming,
}) {
  final vStart = DateTime(pPeriod.year, pPeriod.month);
  final vEnd = DateTime(pPeriod.year, pPeriod.month + 2);
  StatementLine? rBest;
  for (final vLine in pLines) {
    if (vLine.date.isBefore(vStart) || !vLine.date.isBefore(vEnd)) {
      continue;
    }
    if (pIncoming ? vLine.cents <= 0 : vLine.cents >= 0) {
      continue;
    }
    final vLabel = normalizeLabel(vLine.label);
    if (!pWords.any(vLabel.contains)) {
      continue;
    }
    if (rBest == null || vLine.cents.abs() > rBest.cents.abs()) {
      rBest = vLine;
    }
  }

  return rBest == null ? null : (date: rBest.date, cents: rBest.cents.abs());
}

/// Le salaire versé pour le bulletin du mois [pPeriod].
LinkedFlow? findSalary(List<StatementLine> pLines, DateTime pPeriod) =>
    findLinkedFlow(pLines, pPeriod, salaryWords, pIncoming: true);

/// Le loyer reçu pour le mois [pPeriod].
LinkedFlow? findRent(List<StatementLine> pLines, DateTime pPeriod) =>
    findLinkedFlow(pLines, pPeriod, rentWords, pIncoming: true);

/// L'impôt payé pour le mois [pPeriod].
LinkedFlow? findTaxPayment(List<StatementLine> pLines, DateTime pPeriod) =>
    findLinkedFlow(pLines, pPeriod, taxWords, pIncoming: false);
