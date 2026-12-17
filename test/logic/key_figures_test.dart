import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/key_figures.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/rental_lease.dart';
import 'package:jalon/logic/statement.dart';

void main() {
  test('les bilans comptent le coût de l\'année, les économies et les échéances', () {
    final vNow = DateTime(2026, 12, 17);
    final vItems = [
      JalonItem(
        id: 'a',
        family: DueFamily.subscription,
        name: 'Box fictive',
        amountCents: 3000,
        period: BillingPeriod.monthly,
        renewal: DateTime(2026, 12, 30),
      ),
      const JalonItem(
        id: 'b',
        family: DueFamily.subscription,
        name: 'Ancien abonnement',
        amountCents: 1000,
        period: BillingPeriod.monthly,
        stopped: true,
      ),
    ];
    final vFigures = reviewFigures(vItems, vNow);

    expect(vFigures.savedYearlyCents, 12000);
    expect(vFigures.yearlyCents, greaterThanOrEqualTo(36000));
    expect(vFigures.upcoming, 1);
    expect(vFigures.incomplete, greaterThanOrEqualTo(0));
  });

  test('les logements donnent loyers, dépenses, solde et mois en retard', () {
    final vData = RentalData(
      units: const [RentalUnit(id: 's', name: 'Studio')],
      rents: const [RentalRent(unitId: 's', year: 2026, cents: 600000)],
      expenses: [
        RentalExpense(
          id: 'e',
          unitId: 's',
          kind: RentalExpenseKind.repair,
          amountCents: 150000,
          paidOn: DateTime(2026, 4, 2),
        ),
      ],
      leases: [
        RentalLease(
          unitId: 's',
          tenant: 'Locataire fictif',
          start: DateTime(2026, 11),
          rentCents: 50000,
        ),
      ],
    );
    final vFigures = rentalFigures(vData, 2026, DateTime(2026, 12, 17));

    expect(vFigures.rents, 600000);
    expect(vFigures.expenses, 150000);
    expect(vFigures.balance, 450000);
    expect(vFigures.late, 2);
  });

  test('les relevés donnent la période, les entrées, les sorties et la moyenne du mois', () {
    expect(statementFigures(const []), isNull);
    final vFigures = statementFigures([
      StatementLine(date: DateTime(2026, 10, 3), label: 'SALAIRE', cents: 200000),
      StatementLine(date: DateTime(2026, 9, 28), label: 'LOYER', cents: -80000),
      StatementLine(date: DateTime(2026, 11, 5), label: 'COURSES', cents: -10000),
    ])!;

    expect(vFigures.first, DateTime(2026, 9, 28));
    expect(vFigures.last, DateTime(2026, 11, 5));
    expect(vFigures.months, 3);
    expect(vFigures.income, 200000);
    expect(vFigures.spending, 90000);
    expect(vFigures.balance, 110000);
    expect(vFigures.spendingPerMonth, 30000);
  });
}
