/// État de l'accueil en un coup d'œil : quatre repères chiffrés et un feu global, sans phrase.
library;

import 'agenda.dart';
import 'budget_alert.dart';
import 'due.dart';
import 'levels.dart';
import 'statement_indicators.dart';
import 'statement_watch.dart';
import 'weekly_send.dart';

enum StatusKind { urgent, budget, papers, warranties, send }

class StatusTile {
  const StatusTile({required this.kind, required this.level, required this.count});

  final StatusKind kind;
  final IndicatorLevel level;
  final int count;
}

/// L'envoi vers le PC : son niveau et le nombre de jours depuis le dernier envoi (0 si jamais fait).
class SendStatus {
  const SendStatus({required this.level, required this.days});

  final SendLevel level;
  final int days;
}

/// L'état de l'envoi [pSend] à [pNow] ; null quand l'envoi n'est pas prêt (pas de repère alors).
SendStatus? sendStatusOf(WeeklySend pSend, DateTime pNow) {
  final vLevel = sendLevelOf(pSend, pNow);
  if (vLevel == null) {
    return null;
  }
  final vLast = pSend.lastSent;
  final vDays = vLast == null || vLast.isAfter(pNow) ? 0 : pNow.difference(vLast).inDays;

  return SendStatus(level: vLevel, days: vDays);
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
  SendStatus? pSend,
}) {
  final vUrgent = pEvents.where((pEvent) => levelOf(pEvent, pNow) == DueLevel.urgent).length;
  final vWarranties = pEvents.where((pEvent) {
    final vDays = daysUntil(pEvent.date, pNow);

    return pEvent.kind == DueKind.expiry && vDays >= 0 && vDays <= warrantySoonDays;
  }).length;
  final vAlerts = pBudget?.alerts ?? const <BudgetAlert>[];
  final vWatch = pBudget?.watch ?? const <WatchAlert>[];

  return [
    StatusTile(kind: StatusKind.urgent, level: _byCount(vUrgent), count: vUrgent),
    StatusTile(
      kind: StatusKind.budget,
      level:
          vAlerts.any((pAlert) => pAlert.over) ||
              vWatch.any((pOne) => pOne.kind == WatchKind.overdraft)
          ? IndicatorLevel.bad
          : vAlerts.isNotEmpty || vWatch.isNotEmpty
          ? IndicatorLevel.warn
          : IndicatorLevel.good,
      count: vAlerts.length + vWatch.length,
    ),
    if (pLatePapers != null)
      StatusTile(kind: StatusKind.papers, level: _byCount(pLatePapers), count: pLatePapers),
    StatusTile(
      kind: StatusKind.warranties,
      level: vWarranties == 0 ? IndicatorLevel.good : IndicatorLevel.warn,
      count: vWarranties,
    ),
    if (pSend != null)
      StatusTile(
        kind: StatusKind.send,
        level: switch (pSend.level) {
          SendLevel.fresh => IndicatorLevel.good,
          SendLevel.late => IndicatorLevel.warn,
          SendLevel.silent => IndicatorLevel.bad,
        },
        count: pSend.days,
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
