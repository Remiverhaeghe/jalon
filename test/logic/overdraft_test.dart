import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/overdraft.dart';
import 'package:jalon/logic/statement_categories.dart';
import 'package:jalon/logic/statement_recurring.dart';

DetectedSubscription _payment(String pKey, int pCents, int pDay) => DetectedSubscription(
  key: pKey,
  label: pKey,
  cents: pCents,
  period: BillingPeriod.monthly,
  count: 4,
  last: DateTime(2026, 11, pDay),
  next: DateTime(2026, 12, pDay),
  category: StatementCategory.bills,
);

void main() {
  test('le solde passe sous zéro au paiement qui le fait basculer', () {
    final vForecast = overdraftForecast(30000, [
      _payment('loyer', 50000, 5),
      _payment('assurance', 10000, 12),
      _payment('mobile', 2000, 20),
    ]);

    expect(vForecast.overdrawn, isTrue);
    expect(vForecast.firstNegative, DateTime(2026, 12, 5));
    expect(vForecast.lowestCents, -32000);
    expect(vForecast.adviceCents, 32000);
  });

  test('un solde suffisant ne prévoit aucun découvert', () {
    final vForecast = overdraftForecast(100000, [_payment('loyer', 50000, 5)]);

    expect(vForecast.overdrawn, isFalse);
    expect(vForecast.adviceCents, 0);
    expect(vForecast.lowestCents, 50000);
  });

  test('sans paiement, le solde reste le plus bas', () {
    expect(overdraftForecast(-2000, const []).lowestCents, -2000);
  });

  test('seuls les paiements entre aujourd\'hui et la fin du mois comptent', () {
    final vUntil = paymentsUntil(
      [_payment('a', 1000, 2), _payment('b', 1000, 15), _payment('c', 1000, 31)],
      DateTime(2026, 12, 10),
      DateTime(2026, 12, 30),
    );

    expect(vUntil.map((pFound) => pFound.key), ['b']);
  });

  test('le solde est projeté sur trente jours, au-delà de la fin du mois', () {
    expect(overdraftHorizon(DateTime(2026, 12, 20, 15)), DateTime(2027, 1, 19));
    expect(overdraftHorizon(DateTime(2026, 1, 31)), DateTime(2026, 3, 2));
  });
}
