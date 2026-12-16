import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/rental_lease.dart';
import 'package:jalon/logic/rental_yield.dart';

void main() {
  const vUnit = RentalUnit(id: 'v', name: 'Studio fictif', priceCents: 12000000);

  RentalExpense expense(String pId, RentalExpenseKind pKind, int pCents) => RentalExpense(
    id: pId,
    unitId: 'v',
    kind: pKind,
    amountCents: pCents,
    paidOn: DateTime(2026, 4, 1),
  );

  test('le rendement net retire les charges courantes, pas le crédit ni les gros travaux', () {
    final vData = const RentalData(units: [vUnit])
        .withRent('v', 2026, 780000)
        .withExpense(expense('t', RentalExpenseKind.propertyTax, 90000))
        .withExpense(expense('a', RentalExpenseKind.insurance, 20000))
        .withExpense(expense('i', RentalExpenseKind.loanInterest, 150000))
        .withExpense(expense('g', RentalExpenseKind.improvement, 500000));

    final vYield = unitYield(vData, vUnit, 2026);

    expect(vYield.rents, 780000);
    expect(vYield.costs, 110000);
    expect(vYield.gross, closeTo(0.065, 0.0001));
    expect(vYield.net, closeTo(0.0558, 0.0001));
    expect(vYield.vacantMonths, isNull);
  });

  test('sans prix de revient, pas de rendement ; la vacance compte les mois sans bail', () {
    final vData =
        const RentalData(
          units: [RentalUnit(id: 'v', name: 'Studio')],
        ).withLease(
          RentalLease(
            unitId: 'v',
            tenant: 'Locataire fictif',
            start: DateTime(2026, 3, 15),
            rentCents: 65000,
          ),
        );

    final vYield = unitYield(vData, vData.units.single, 2026);

    expect(vYield.gross, isNull);
    expect(vYield.net, isNull);
    expect(vYield.vacantMonths, 2);
  });

  test('le prix de revient se relit, absent il vaut zéro', () {
    expect(RentalUnit.fromJson(vUnit.toJson())!.priceCents, 12000000);
    expect(const RentalUnit(id: 'v', name: 'S').toJson().containsKey('price'), isFalse);
  });
}
