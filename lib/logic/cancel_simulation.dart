/// Simulateur « et si je résilie » : ce que l'on économise en arrêtant des abonnements choisis, et
/// à quelle date l'arrêt prend vraiment effet (préavis compris). Aucune économie n'est devinée : on
/// ne compte que les montants saisis.
library;

import 'agenda.dart';
import 'due.dart';
import 'item.dart';
import 'money.dart';

/// Ce qui se passe pour un abonnement résilié.
class CancelRow {
  const CancelRow({
    required this.item,
    required this.yearlyCents,
    required this.noticeLimit,
    required this.exitDate,
    required this.noticeMissed,
  });

  final JalonItem item;
  final int yearlyCents;

  /// Dernier jour pour envoyer la résiliation avant le prochain renouvellement ; null sans préavis.
  final DateTime? noticeLimit;

  /// Date où l'abonnement s'arrête vraiment ; null sans date de renouvellement.
  final DateTime? exitDate;

  /// Vrai quand la date limite du préavis est passée : l'arrêt attend le renouvellement suivant.
  final bool noticeMissed;
}

/// Résultat de la simulation.
class CancelSimulation {
  const CancelSimulation({required this.rows, required this.yearlyCents});

  final List<CancelRow> rows;
  final int yearlyCents;

  int get monthlyCents => perMonthCents(yearlyCents);

  int get horizonCents => overHorizonCents(yearlyCents);

  /// Dernière date d'effet parmi les lignes, null quand aucune n'a de date.
  DateTime? get lastExit {
    DateTime? rLast;
    for (final vRow in rows) {
      final vDate = vRow.exitDate;
      if (vDate != null && (rLast == null || vDate.isAfter(rLast))) {
        rLast = vDate;
      }
    }

    return rLast;
  }
}

/// Les abonnements en cours qu'on peut choisir de résilier, les plus coûteux d'abord.
List<JalonItem> cancellable(Iterable<JalonItem> pItems) {
  final rList = [
    for (final vItem in pItems)
      if (vItem.family == DueFamily.subscription &&
          !vItem.stopped &&
          subscriptionYearlyCents(vItem) > 0)
        vItem,
  ]..sort((pA, pB) => subscriptionYearlyCents(pB).compareTo(subscriptionYearlyCents(pA)));

  return rList;
}

/// Simule la résiliation des abonnements dont l'identifiant est dans [pIds].
CancelSimulation simulateCancel(Iterable<JalonItem> pItems, Set<String> pIds, DateTime pNow) {
  final rRows = <CancelRow>[];
  var vYearly = 0;
  for (final vItem in cancellable(pItems)) {
    if (!pIds.contains(vItem.id)) {
      continue;
    }
    final vYear = subscriptionYearlyCents(vItem);
    vYearly += vYear;
    var vExit = nextRenewal(vItem, pNow);
    final vNotice = vItem.noticeDays;
    DateTime? vLimit;
    var vMissed = false;
    if (vExit != null && vNotice != null) {
      vLimit = DateTime(vExit.year, vExit.month, vExit.day - vNotice);
      if (daysUntil(vLimit, pNow) < 0) {
        vMissed = true;
        vExit = nextRenewal(vItem, DateTime(vExit.year, vExit.month, vExit.day + 1));
        vLimit = vExit == null ? null : DateTime(vExit.year, vExit.month, vExit.day - vNotice);
      }
    }
    rRows.add(
      CancelRow(
        item: vItem,
        yearlyCents: vYear,
        noticeLimit: vLimit,
        exitDate: vExit,
        noticeMissed: vMissed,
      ),
    );
  }

  return CancelSimulation(rows: rRows, yearlyCents: vYearly);
}
