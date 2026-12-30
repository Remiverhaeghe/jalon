/// Ce qui a changé entre les deux derniers bulletins : net, brut, primes, congés. Rien n'est
/// affiché quand il n'y a pas deux bulletins ou quand la valeur manque sur l'un des deux.
library;

import 'payslips.dart';

class PayslipDigest {
  const PayslipDigest({this.netDiffCents, this.grossDiffCents, this.leaveDiffCenti});

  /// Net payé de ce mois moins celui d'avant, en centimes.
  final int? netDiffCents;

  /// Brut de ce mois moins celui d'avant.
  final int? grossDiffCents;

  /// Solde de congés (période en cours) de ce mois moins celui d'avant, en centièmes de jour.
  final int? leaveDiffCenti;

  bool get hasAny => netDiffCents != null || grossDiffCents != null || leaveDiffCenti != null;
}

int? _diff(int? pNow, int? pBefore) => pNow == null || pBefore == null ? null : pNow - pBefore;

/// Compare les deux derniers de [pSlips] (ceux d'une seule personne) ; null sans deux bulletins ou
/// sans aucune différence lisible.
PayslipDigest? payslipDigest(List<PayslipFacts> pSlips) {
  if (pSlips.length < 2) {
    return null;
  }
  final vSlips = [...pSlips]..sort((pA, pB) => pA.period.compareTo(pB.period));
  final vLast = vSlips[vSlips.length - 1];
  final vBefore = vSlips[vSlips.length - 2];
  final vDigest = PayslipDigest(
    netDiffCents: _diff(vLast.netCents, vBefore.netCents),
    grossDiffCents: _diff(vLast.grossCents, vBefore.grossCents),
    leaveDiffCenti: _diff(vLast.leaveCurBalance, vBefore.leaveCurBalance),
  );

  return vDigest.hasAny ? vDigest : null;
}
