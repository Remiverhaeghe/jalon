/// Virements entre ses propres comptes : de l'argent qui change de poche ne s'ajoute ni aux
/// revenus ni aux dépenses. Un virement sorti d'un compte et entré le même jour sur un autre
/// (même montant, sens contraire) se repère par paire et sort de l'analyse ; l'épargne seule d'un
/// côté (livret, assurance vie…) se lit à ses mots.
library;

import 'statement.dart';
import 'statement_categories.dart';

/// Écart de date maximal entre la sortie et l'entrée d'un même virement.
const transferMaxGap = Duration(days: 4);

const _transferWords = [
  'vir',
  'virement',
  'transfert',
  'versement',
  'livret',
  'epargne',
  'assurance vie',
  'pea',
  'ldds',
  'lep',
  'pel',
];

bool _looksLikeTransfer(String pLabel) {
  final vText = ' ${normalizeLabel(pLabel)} ';

  return _transferWords.any((pWord) => vText.contains(' $pWord '));
}

/// Les opérations sans les virements entre comptes, et ce que ces virements ont déplacé.
class TransferSplit {
  const TransferSplit({
    required this.kept,
    this.movedCents = 0,
    this.pairCount = 0,
    this.savedCents = 0,
  });

  /// Opérations à analyser : tout sauf les paires de virements entre comptes.
  final List<StatementLine> kept;

  /// Somme déplacée entre comptes, comptée une fois par virement, en centimes positifs.
  final int movedCents;
  final int pairCount;

  /// Épargne nette du reste des opérations : mise de côté moins reprises, en centimes (négatif
  /// quand on a puisé plus qu'on n'a mis).
  final int savedCents;
}

/// Sépare les virements entre comptes de [pLines] (rangées du plus ancien au plus récent) : une
/// sortie et une entrée du même montant à [transferMaxGap] près, dont l'un des libellés parle d'un
/// virement ou d'une épargne. Chaque opération n'entre que dans une paire.
TransferSplit splitTransfers(
  List<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vIncoming = <int, List<int>>{};
  for (var vAt = 0; vAt < pLines.length; vAt++) {
    if (pLines[vAt].cents > 0) {
      vIncoming.putIfAbsent(pLines[vAt].cents, () => []).add(vAt);
    }
  }
  final vPaired = <int>{};
  var vMoved = 0;
  var vPairs = 0;
  for (var vAt = 0; vAt < pLines.length; vAt++) {
    final vOut = pLines[vAt];
    if (vOut.cents >= 0) {
      continue;
    }
    int? vBest;
    for (final vCandidate in vIncoming[-vOut.cents] ?? const <int>[]) {
      final vIn = pLines[vCandidate];
      if (vPaired.contains(vCandidate) ||
          vIn.date.difference(vOut.date).abs() > transferMaxGap ||
          !(_looksLikeTransfer(vOut.label) || _looksLikeTransfer(vIn.label))) {
        continue;
      }
      if (vBest == null ||
          vIn.date.difference(vOut.date).abs() <
              pLines[vBest].date.difference(vOut.date).abs()) {
        vBest = vCandidate;
      }
    }
    if (vBest != null) {
      vPaired
        ..add(vAt)
        ..add(vBest);
      vMoved += -vOut.cents;
      vPairs++;
    }
  }
  // Un virement seul, que l'utilisateur ou ses mots rangent en « virement interne » : l'autre compte
  // n'est pas lu, mais l'argent n'a pas quitté la maison.
  for (var vAt = 0; vAt < pLines.length; vAt++) {
    final vLine = pLines[vAt];
    if (!vPaired.contains(vAt) &&
        categorize(vLine.label, vLine.cents, pOverrides: pOverrides) ==
            StatementCategory.transfer) {
      vPaired.add(vAt);
      if (vLine.cents < 0) {
        vMoved += -vLine.cents;
        vPairs++;
      }
    }
  }
  final vKept = [
    for (var vAt = 0; vAt < pLines.length; vAt++)
      if (!vPaired.contains(vAt)) pLines[vAt],
  ];
  var vSaved = 0;
  for (final vLine in vKept) {
    if (categorize(vLine.label, vLine.cents, pOverrides: pOverrides) == StatementCategory.savings) {
      vSaved -= vLine.cents;
    }
  }

  return TransferSplit(kept: vKept, movedCents: vMoved, pairCount: vPairs, savedCents: vSaved);
}
