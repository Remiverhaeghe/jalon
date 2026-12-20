/// État de l'accueil en un coup d'œil : quatre repères chiffrés et un feu global, sans phrase.
library;

import 'agenda.dart';
import 'budget_alert.dart';
import 'due.dart';
import 'levels.dart';
import 'statement_indicators.dart';

enum StatusKind { urgent, budget, papers, warranties }

class StatusTile {
  const StatusTile({required this.kind, required this.level, required this.count});

  final StatusKind kind;
  final IndicatorLevel level;
  final int count;
}

/// Dans combien de jours une fin de garantie compte comme proche.
const warrantySoonDays = 60;

IndicatorLevel _byCount(int pCount) => pCount == 0
    ? IndicatorLevel.good
    : pCount <= 2
    ? IndicatorLevel.warn
    : IndicatorLevel.bad;

/// Les quatre repères de [pEvents], des alertes de budget [pBudget] et de [pLatePapers] papiers en
/// retard (null quand les papiers ne sont pas suivis : le repère est alors absent).
List<StatusTile> homeStatus(
  Iterable<DueEvent> pEvents,
  DateTime pNow, {
  BudgetAlerts? pBudget,
  int? pLatePapers,
}) {
  final vUrgent = pEvents.where((pEvent) => levelOf(pEvent, pNow) == DueLevel.urgent).length;
  final vWarranties = pEvents.where((pEvent) {
    final vDays = daysUntil(pEvent.date, pNow);

    return pEvent.kind == DueKind.expiry && vDays >= 0 && vDays <= warrantySoonDays;
  }).length;
  final vAlerts = pBudget?.alerts ?? const <BudgetAlert>[];

  return [
    StatusTile(kind: StatusKind.urgent, level: _byCount(vUrgent), count: vUrgent),
    StatusTile(
      kind: StatusKind.budget,
      level: vAlerts.any((pAlert) => pAlert.over)
          ? IndicatorLevel.bad
          : vAlerts.isNotEmpty
          ? IndicatorLevel.warn
          : IndicatorLevel.good,
      count: vAlerts.length,
    ),
    if (pLatePapers != null)
      StatusTile(kind: StatusKind.papers, level: _byCount(pLatePapers), count: pLatePapers),
    StatusTile(
      kind: StatusKind.warranties,
      level: vWarranties == 0 ? IndicatorLevel.good : IndicatorLevel.warn,
      count: vWarranties,
    ),
  ];
}

/// Le pire niveau des repères : le feu global.
IndicatorLevel overallLevel(Iterable<StatusTile> pTiles) {
  var rLevel = IndicatorLevel.good;
  for (final vTile in pTiles) {
    if (vTile.level.index > rLevel.index) {
      rLevel = vTile.level;
    }
  }

  return rLevel;
}
