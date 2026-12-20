import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/budget_alert.dart';
import 'package:jalon/logic/statement_categories.dart';
import 'package:jalon/logic/statement_review.dart';

void main() {
  test(
    'seuls les plafonds atteints à 80 % ou plus donnent une alerte, les plus forts d\'abord',
    () {
      final vAlerts = budgetAlertsOf([
        const BudgetStatus(category: StatementCategory.cash, spentCents: 5000, limitCents: 10000),
        const BudgetStatus(category: StatementCategory.fees, spentCents: 8500, limitCents: 10000),
        const BudgetStatus(
          category: StatementCategory.savings,
          spentCents: 15000,
          limitCents: 10000,
        ),
        const BudgetStatus(category: StatementCategory.shopping, spentCents: 100, limitCents: 0),
      ], DateTime(2026, 11));

      expect(vAlerts.month, DateTime(2026, 11));
      expect(vAlerts.alerts.map((pAlert) => pAlert.category), [
        StatementCategory.savings,
        StatementCategory.fees,
      ]);
      expect(vAlerts.alerts.first.over, isTrue);
      expect(vAlerts.alerts.last.over, isFalse);
    },
  );

  test('les alertes se gardent en JSON et se relisent, un contenu abîmé donne rien', () {
    final vAlerts = budgetAlertsOf([
      const BudgetStatus(category: StatementCategory.fees, spentCents: 9000, limitCents: 10000),
    ], DateTime(2026, 11));

    final vBack = BudgetAlerts.fromJson(vAlerts.toJson());

    expect(vBack.month, DateTime(2026, 11));
    expect(vBack.alerts.single.category, StatementCategory.fees);
    expect(vBack.alerts.single.spentCents, 9000);
    expect(BudgetAlerts.fromJson(null).alerts, isEmpty);
    expect(BudgetAlerts.fromJson({'month': 'x', 'alerts': 3}).alerts, isEmpty);
    expect(
      BudgetAlerts.fromJson({
        'month': '2026-11-01',
        'alerts': [
          'x',
          {'c': 'inconnue', 's': 1, 'l': 2},
        ],
      }).alerts,
      isEmpty,
    );
  });
}
