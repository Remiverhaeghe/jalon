/// Export de ce qu'on a saisi à la main (comptes, crédits, avances, objectifs d'épargne) en un seul
/// CSV pour un tableur : séparateur point-virgule, montants à la virgule. Le fichier part par la
/// feuille de partage, sur un geste ; rien n'est envoyé ailleurs.
library;

import 'advances.dart';
import 'csv.dart';
import 'loans.dart';
import 'net_worth.dart';
import 'savings.dart';

String _euros(int pCents) {
  final vAbs = pCents.abs();
  final vCents = (vAbs % 100).toString().padLeft(2, '0');

  return '${pCents < 0 ? '-' : ''}${vAbs ~/ 100},$vCents';
}

/// Le CSV des saisies : type, nom, montant, détail.
String moneyExportCsv({
  required List<Holding> pHoldings,
  required List<Loan> pLoans,
  required List<Advance> pAdvances,
  required List<SavingsGoal> pGoals,
  required DateTime pNow,
}) {
  final rLines = <String>['type;nom;montant;detail'];
  void add(String pType, String pName, int pCents, String pDetail) =>
      rLines.add([pType, csvCell(pName), _euros(pCents), csvCell(pDetail)].join(';'));
  for (final vOne in pHoldings) {
    add(
      'compte',
      vOne.name,
      vOne.cents,
      vOne.kind == HoldingKind.blocked ? 'bloque' : 'disponible',
    );
  }
  for (final vOne in pLoans) {
    add(
      'credit',
      vOne.name,
      loanState(vOne, pNow).remainingCents,
      'mensualite ${_euros(vOne.paymentCents)}',
    );
  }
  for (final vOne in pAdvances) {
    add('avance', vOne.label, vOne.cents - vOne.repaidCents, vOne.who);
  }
  for (final vOne in pGoals) {
    add('epargne', vOne.name, vOne.savedCents, 'objectif ${_euros(vOne.targetCents)}');
  }

  return rLines.join('\n');
}
