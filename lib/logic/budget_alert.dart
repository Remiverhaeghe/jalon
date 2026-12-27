/// Plafonds de famille proches ou dépassés le dernier mois lu : calculés à l'écran Relevés, gardés
/// dans les réglages pour que l'accueil les montre sans relire les relevés.
library;

import 'item.dart';
import 'statement_categories.dart';
import 'statement_review.dart';
import 'statement_watch.dart';

class BudgetAlert {
  const BudgetAlert({required this.category, required this.spentCents, required this.limitCents});

  final StatementCategory category;
  final int spentCents;
  final int limitCents;

  bool get over => spentCents >= limitCents;
}

/// Alertes d'un mois : les familles dont la dépense a atteint 80 % du plafond, les plus dépassées
/// d'abord.
class BudgetAlerts {
  const BudgetAlerts({required this.month, required this.alerts, this.watch = const []});

  static const empty = BudgetAlerts(month: null, alerts: []);

  final DateTime? month;
  final List<BudgetAlert> alerts;

  /// Repérages : montant hors de l'ordinaire, double prélèvement, prix en hausse, découvert proche.
  final List<WatchAlert> watch;

  BudgetAlerts withWatch(List<WatchAlert> pWatch) =>
      BudgetAlerts(month: month, alerts: alerts, watch: pWatch);

  bool get isEmpty => alerts.isEmpty && watch.isEmpty;

  Map<String, Object?> toJson() => {
    'month': month == null ? null : dateToJson(month!),
    'alerts': [
      for (final vAlert in alerts)
        {'c': vAlert.category.name, 's': vAlert.spentCents, 'l': vAlert.limitCents},
    ],
    if (watch.isNotEmpty) 'w': [for (final vOne in watch) vOne.toJson()],
  };

  static BudgetAlerts fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return empty;
    }
    final vMonth = dateFromJson(pJson['month']);
    final vList = pJson['alerts'];
    if (vMonth == null || vList is! List<Object?>) {
      return empty;
    }
    final vAlerts = <BudgetAlert>[];
    for (final vEntry in vList) {
      if (vEntry is! Map<String, Object?>) {
        continue;
      }
      final vSpent = vEntry['s'];
      final vLimit = vEntry['l'];
      for (final vCategory in StatementCategory.values) {
        if (vCategory.name == vEntry['c'] && vSpent is int && vLimit is int) {
          vAlerts.add(BudgetAlert(category: vCategory, spentCents: vSpent, limitCents: vLimit));
        }
      }
    }

    final vWatchJson = pJson['w'];

    return BudgetAlerts(
      month: vMonth,
      alerts: vAlerts,
      watch: [
        if (vWatchJson is List<Object?>)
          for (final vOne in vWatchJson) ?WatchAlert.fromJson(vOne),
      ],
    );
  }
}

/// Alertes tirées des [pStatuses] du mois [pMonth] : plafonds atteints à 80 % ou plus.
BudgetAlerts budgetAlertsOf(Iterable<BudgetStatus> pStatuses, DateTime pMonth) {
  final vAlerts = [
    for (final vStatus in pStatuses)
      if (vStatus.limitCents > 0 && vStatus.ratio >= 0.8)
        BudgetAlert(
          category: vStatus.category,
          spentCents: vStatus.spentCents,
          limitCents: vStatus.limitCents,
        ),
  ]..sort((pA, pB) => (pB.spentCents / pB.limitCents).compareTo(pA.spentCents / pA.limitCents));

  return BudgetAlerts(month: pMonth, alerts: vAlerts);
}
