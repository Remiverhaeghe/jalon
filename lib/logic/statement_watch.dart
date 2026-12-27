/// Repérage dans les relevés : un montant hors de l'ordinaire, un prélèvement en double, un prix qui
/// monte, un découvert proche. Calculé à l'ouverture sur le dernier mois lu, montré à l'accueil.
library;

import 'income_forecast.dart';
import 'item.dart';
import 'overdraft.dart';
import 'statement.dart';
import 'statement_categories.dart';
import 'statement_recurring.dart';
import 'statement_review.dart';

enum WatchKind { unusual, doubled, priceUp, overdraft }

/// Une chose à regarder : le [label] est celui de la banque (vide pour le découvert), [cents] le
/// montant concerné (le gain ou l'écart pour un prix qui monte, le plus bas solde pour un découvert).
class WatchAlert {
  const WatchAlert({required this.kind, required this.label, required this.cents});

  final WatchKind kind;
  final String label;
  final int cents;

  Map<String, Object?> toJson() => {'k': kind.name, 'l': label, 'c': cents};

  static WatchAlert? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vLabel = pJson['l'];
    final vCents = pJson['c'];
    if (vLabel is! String || vCents is! int) {
      return null;
    }
    for (final vKind in WatchKind.values) {
      if (vKind.name == pJson['k']) {
        return WatchAlert(kind: vKind, label: vLabel, cents: vCents);
      }
    }

    return null;
  }
}

/// Un montant est hors de l'ordinaire à partir de ce multiple du montant habituel du commerçant.
const unusualFactor = 3;

/// Et à partir de ce montant (30 €), pour ne pas relever les petits achats.
const unusualMinCents = 3000;

/// Au plus ce nombre de montants hors de l'ordinaire à la fois.
const unusualMax = 3;

/// Un découvert est « proche » dans ce nombre de jours.
const overdraftSoonDays = 5;

int _median(List<int> pValues) {
  final vSorted = [...pValues]..sort();

  return vSorted[vSorted.length ~/ 2];
}

/// Les alertes de repérage de [pLines] au jour [pNow]. [pBalanceCents], quand le solde est saisi,
/// ajoute le découvert proche. Rien quand il n'y a aucune ligne.
List<WatchAlert> watchAlerts(
  List<StatementLine> pLines,
  DateTime pNow, {
  Map<String, StatementCategory> pOverrides = const {},
  int? pBalanceCents,
}) {
  if (pLines.isEmpty) {
    return const [];
  }
  final vNewest = pLines.map((pLine) => pLine.date).reduce((pA, pB) => pA.isAfter(pB) ? pA : pB);
  final vMonth = monthOf(vNewest);
  final vSubs = detectSubscriptions(pLines, pOverrides: pOverrides);
  final rAlerts = <WatchAlert>[];

  final vUnusual = <WatchAlert>[];
  for (final vLine in pLines) {
    if (vLine.cents >= 0 || monthOf(vLine.date) != vMonth || -vLine.cents < unusualMinCents) {
      continue;
    }
    final vCategory = categorize(vLine.label, vLine.cents, pOverrides: pOverrides);
    if (const [
      StatementCategory.savings,
      StatementCategory.transfer,
      StatementCategory.cash,
    ].contains(vCategory)) {
      continue;
    }
    final vKey = merchantKey(vLine.label);
    final vBefore = [
      for (final vOther in pLines)
        if (vOther.cents < 0 &&
            monthOf(vOther.date).isBefore(vMonth) &&
            merchantKey(vOther.label) == vKey)
          -vOther.cents,
    ];
    if (vBefore.length >= 3 && -vLine.cents >= _median(vBefore) * unusualFactor) {
      vUnusual.add(WatchAlert(kind: WatchKind.unusual, label: vLine.label, cents: -vLine.cents));
    }
  }
  vUnusual.sort((pA, pB) => pB.cents.compareTo(pA.cents));
  rAlerts.addAll(vUnusual.take(unusualMax));

  for (final vSub in vSubs) {
    if (vSub.period != BillingPeriod.monthly) {
      continue;
    }
    final vSame = pLines.where(
      (pLine) =>
          pLine.cents < 0 &&
          monthOf(pLine.date) == vMonth &&
          merchantKey(pLine.label) == vSub.key &&
          (-pLine.cents - vSub.cents).abs() <= vSub.cents * 0.15,
    );
    if (vSame.length >= 2) {
      rAlerts.add(WatchAlert(kind: WatchKind.doubled, label: vSub.label, cents: vSub.cents));
    }
  }

  for (final vSub in vSubs) {
    final vBefore = vSub.previousCents;
    if (vBefore != null && vSub.cents > vBefore && monthOf(vSub.last) == vMonth) {
      rAlerts.add(
        WatchAlert(kind: WatchKind.priceUp, label: vSub.label, cents: vSub.cents - vBefore),
      );
    }
  }

  if (pBalanceCents != null) {
    final vToday = DateTime(pNow.year, pNow.month, pNow.day);
    final vEnd = DateTime(pNow.year, pNow.month + 1, 0);
    final vForecast = overdraftForecast(
      pBalanceCents,
      paymentsUntil(vSubs, vToday, vEnd),
      pIncomes: incomesUntil(detectIncomes(pLines, pOverrides: pOverrides), pLines, vToday, vEnd),
    );
    final vFirst = vForecast.firstNegative;
    if (vFirst != null && vFirst.difference(vToday).inDays <= overdraftSoonDays) {
      rAlerts.add(WatchAlert(kind: WatchKind.overdraft, label: '', cents: vForecast.lowestCents));
    }
  }

  return rAlerts;
}
