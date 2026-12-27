import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/cash_flow.dart';
import 'package:jalon/logic/month_lights.dart';

CashFlowMonth _month(int pMonth, int pIncome, int pSpent) => CashFlowMonth(
  month: DateTime(2026, pMonth),
  incomeCents: pIncome,
  spentCents: pSpent,
  savedCents: 0,
);

void main() {
  test('le feu d\'un mois suit ce qui reste des entrées', () {
    expect(monthLight(_month(1, 200000, 150000)), MonthLight.good);
    expect(monthLight(_month(1, 200000, 180000)), MonthLight.good);
    expect(monthLight(_month(1, 200000, 195000)), MonthLight.watch);
    expect(monthLight(_month(1, 200000, 210000)), MonthLight.bad);
    expect(monthLight(_month(1, 0, 10000)), isNull);
  });
}
