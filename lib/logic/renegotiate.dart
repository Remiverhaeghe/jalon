import 'due.dart';
import 'item.dart';
import 'money.dart';

/// Pourquoi un contrat mérite un coup d'œil.
enum RenegotiateReason { recentRise, renewalSoon, costly }

/// Fenêtre, en jours, où un renouvellement proche rend la renégociation facile.
const renewalWindowDays = 120;

/// Fenêtre, en jours, où une hausse de prix est considérée comme récente.
const recentRiseDays = 365;

/// Un contrat à regarder : son coût annuel et les raisons de le regarder.
class RenegotiateCandidate {
  const RenegotiateCandidate({
    required this.item,
    required this.yearlyCents,
    required this.reasons,
    this.riseYearlyCents = 0,
  });

  final JalonItem item;
  final int yearlyCents;
  final List<RenegotiateReason> reasons;

  /// Ce que les hausses des douze derniers mois ajoutent à l'année, en centimes.
  final int riseYearlyCents;
}

/// Les abonnements en cours à regarder, ceux qui ont le plus de raisons puis le plus cher d'abord :
/// une hausse de prix dans l'année, un renouvellement dans les [renewalWindowDays] jours, un coût
/// annuel d'au moins [pCostlyCents]. Aucune économie n'est devinée : seuls les faits saisis comptent.
List<RenegotiateCandidate> renegotiationCandidates(
  Iterable<JalonItem> pItems,
  DateTime pNow, {
  int pCostlyCents = 30000,
}) {
  final rFound = <RenegotiateCandidate>[];
  for (final vItem in pItems) {
    if (vItem.family != DueFamily.subscription || vItem.stopped || vItem.isPaused(pNow)) {
      continue;
    }
    final vYearly = subscriptionYearlyCents(vItem);
    if (vYearly <= 0) {
      continue;
    }
    final vPayments = 12 ~/ (vItem.period?.months ?? 12);
    var vRise = 0;
    for (final vChange in vItem.priceChanges) {
      final vAge = daysUntil(pNow, vChange.date);
      if (vChange.deltaCents > 0 && vAge >= 0 && vAge <= recentRiseDays) {
        vRise += vChange.deltaCents * vPayments;
      }
    }
    final vRenewal = vItem.renewal;
    final vDays = vRenewal == null ? null : daysUntil(vRenewal, pNow);
    final vReasons = [
      if (vRise > 0) RenegotiateReason.recentRise,
      if (vDays != null && vDays >= 0 && vDays <= renewalWindowDays) RenegotiateReason.renewalSoon,
      if (vYearly >= pCostlyCents) RenegotiateReason.costly,
    ];
    if (vReasons.isNotEmpty) {
      rFound.add(
        RenegotiateCandidate(
          item: vItem,
          yearlyCents: vYearly,
          reasons: vReasons,
          riseYearlyCents: vRise,
        ),
      );
    }
  }
  rFound.sort((pA, pB) {
    final vByReasons = pB.reasons.length.compareTo(pA.reasons.length);

    return vByReasons != 0 ? vByReasons : pB.yearlyCents.compareTo(pA.yearlyCents);
  });

  return rFound;
}
