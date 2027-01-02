/// Le bilan du dernier mois lu : ce qui reste, ce qui a été dépensé (et l'écart avec le mois
/// d'avant), ce qui a été mis de côté et les abonnements dont le prix a bougé.
library;

import 'cash_flow.dart';
import 'month_lights.dart';
import 'statement.dart';
import 'statement_categories.dart';
import 'statement_recurring.dart';
import 'statement_review.dart';

class MonthReport {
  const MonthReport({
    required this.month,
    required this.flow,
    required this.spentChangePercent,
    required this.priceChanges,
  });

  final DateTime month;
  final CashFlowMonth flow;

  /// Écart des dépenses avec le mois d'avant en pourcent (positif : on a dépensé plus) ; null
  /// sans mois d'avant ou sans dépense ce mois-là.
  final int? spentChangePercent;

  /// Les abonnements vus dans le mois dont le prix n'est plus celui du paiement d'avant.
  final List<DetectedSubscription> priceChanges;

  /// Le feu du mois ; null sans entrée.
  MonthLight? get light => monthLight(flow);
}

/// Le bilan du dernier mois de [pLines] ; null sans ligne.
MonthReport? monthReport(
  Iterable<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vFlow = cashFlow(pLines, pMonths: 2, pOverrides: pOverrides);
  if (vFlow.isEmpty) {
    return null;
  }
  final vLast = vFlow.last;
  final vBefore = vFlow.length > 1 ? vFlow[vFlow.length - 2] : null;
  final vChange = vBefore == null || vBefore.spentCents <= 0
      ? null
      : ((vLast.spentCents - vBefore.spentCents) * 100 / vBefore.spentCents).round();

  return MonthReport(
    month: vLast.month,
    flow: vLast,
    spentChangePercent: vChange,
    priceChanges: [
      for (final vSub in detectSubscriptions(pLines, pOverrides: pOverrides))
        if (vSub.previousCents != null && monthOf(vSub.last) == vLast.month) vSub,
    ],
  );
}
