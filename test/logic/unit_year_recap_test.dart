import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/unit_year_recap.dart';

void main() {
  test('loyers et dépenses de l\'année, logement par logement', () {
    final vRental = RentalData(
      units: const [
        RentalUnit(id: 'a', name: 'Studio'),
        RentalUnit(id: 'b', name: 'T2'),
      ],
      rents: const [
        RentalRent(unitId: 'a', year: 2026, cents: 600000),
        RentalRent(unitId: 'a', year: 2025, cents: 500000),
        RentalRent(unitId: 'b', year: 2026, cents: 900000),
      ],
      expenses: [
        RentalExpense(
          id: 'x',
          unitId: 'a',
          kind: RentalExpenseKind.repair,
          amountCents: 150000,
          paidOn: DateTime(2026, 4, 2),
        ),
        RentalExpense(
          id: 'y',
          unitId: 'a',
          kind: RentalExpenseKind.repair,
          amountCents: 99000,
          paidOn: DateTime(2025, 4, 2),
        ),
      ],
    );
    final vRecaps = unitYearRecaps(vRental, 2026);

    expect(vRecaps.map((v) => v.unit.id), ['a', 'b']);
    expect(vRecaps[0].rentsCents, 600000);
    expect(vRecaps[0].expensesCents, 150000);
    expect(vRecaps[0].netCents, 450000);
    expect(vRecaps[1].netCents, 900000);
    expect(unitYearRecaps(const RentalData(), 2026), isEmpty);
  });
}
