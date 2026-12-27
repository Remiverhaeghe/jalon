import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/daily_spending.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/item.dart' show BillingPeriod;
import 'package:jalon/logic/statement_categories.dart';
import 'package:jalon/logic/statement_recurring.dart';

StatementLine _line(int pMonth, int pDay, String pLabel, int pCents) =>
    StatementLine(date: DateTime(2026, pMonth, pDay), label: pLabel, cents: pCents);

DetectedSubscription _sub(String pKey, int pCents, DateTime pNext) => DetectedSubscription(
  key: pKey,
  label: pKey,
  cents: pCents,
  period: BillingPeriod.monthly,
  count: 3,
  last: pNext.subtract(const Duration(days: 30)),
  next: pNext,
  category: StatementCategory.bills,
);

void main() {
  test('les paiements des trente prochains jours, dans l\'ordre, avec leur total', () {
    final vNow = DateTime(2026, 12, 6, 10);
    final vFound = [
      _sub('loin', 5000, DateTime(2027, 2, 1)),
      _sub('tard', 2000, DateTime(2026, 12, 30)),
      _sub('tot', 1000, DateTime(2026, 12, 6)),
      _sub('passe', 900, DateTime(2026, 12, 5)),
    ];

    final vList = upcomingPayments(vFound, vNow);

    expect(vList.map((pOne) => pOne.key), ['tot', 'tard']);
    expect(paymentsTotalCents(vList), 3000);
  });

  test('les petites sorties répétées du dernier mois', () {
    final vLines = [
      _line(11, 3, 'BOULANGERIE TEST', -400),
      _line(12, 2, 'BOULANGERIE TEST', -450),
      _line(12, 9, 'BOULANGERIE TEST', -500),
      _line(12, 16, 'BOULANGERIE TEST', -350),
      _line(12, 4, 'CAFE DU COIN TEST', -300),
      _line(12, 5, 'CAFE DU COIN TEST', -300),
      _line(12, 6, 'GROSSE ENSEIGNE TEST', -9000),
      _line(12, 7, 'GROSSE ENSEIGNE TEST', -9000),
      _line(12, 8, 'GROSSE ENSEIGNE TEST', -9000),
    ];

    final vLeaks = smallLeaks(vLines)!;

    expect(vLeaks.month, DateTime(2026, 12));
    expect(vLeaks.top.single.cents, 1300);
    expect(vLeaks.count, 3);
    expect(vLeaks.totalCents, 1300);
    expect(smallLeaks(const []), isNull);
    expect(smallLeaks([_line(12, 2, 'CAFE DU COIN TEST', -300)]), isNull);
  });

  test('les commerçants où l\'on dépense le plus, avec l\'écart face aux deux mois d\'avant', () {
    final vLines = [
      _line(10, 5, 'LIBRAIRIE TEST', -5000),
      _line(11, 5, 'LIBRAIRIE TEST', -5000),
      _line(12, 5, 'LIBRAIRIE TEST', -7500),
      _line(12, 6, 'GARAGE TEST', -20000),
      _line(12, 7, 'SALAIRE ENTREPRISE TEST', 200000),
    ];

    final vTop = topMerchants(vLines);

    expect(vTop.first.cents, 20000);
    expect(vTop.first.changePercent, isNull);
    expect(vTop.last.cents, 7500);
    expect(vTop.last.changePercent, 50);
    expect(topMerchants(const []), isEmpty);
  });
}
