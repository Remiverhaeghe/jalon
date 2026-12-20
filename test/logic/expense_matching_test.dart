import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/expense_matching.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/statement.dart';

StatementLine _line(String pLabel, int pCents, [int pDay = 5]) =>
    StatementLine(date: DateTime(2026, 10, pDay), label: pLabel, cents: pCents);

void main() {
  const vData = RentalData(
    units: [RentalUnit(id: 'v', name: 'Studio fictif')],
  );

  test('la nature se lit dans le libellé', () {
    expect(expenseKindOfLabel('PRLV TAXE FONCIERE 2026'), RentalExpenseKind.propertyTax);
    expect(expenseKindOfLabel('Assurance PNO Test'), RentalExpenseKind.insurance);
    expect(expenseKindOfLabel('Syndic Fictif appel de fonds'), RentalExpenseKind.coproProvision);
    expect(expenseKindOfLabel('Agence Test honoraires'), RentalExpenseKind.management);
    expect(expenseKindOfLabel('CARTE Boulangerie'), isNull);
  });

  test('seules les sorties sont proposées, une fois, et pas celles déjà notées', () {
    final vLines = [
      _line('TAXE FONCIERE', -80000),
      _line('TAXE FONCIERE', -80000),
      _line('Remboursement taxe fonciere', 5000),
      _line('Syndic Fictif', -30000, 10),
    ];
    final vFound = matchRentalExpenses(vLines, vData);

    expect(vFound.map((pMatch) => pMatch.kind), [
      RentalExpenseKind.propertyTax,
      RentalExpenseKind.coproProvision,
    ]);
    expect(vFound.first.expense.amountCents, 80000);

    final vNoted = vData.withExpense(vFound.first.expense);

    expect(matchRentalExpenses(vLines, vNoted), hasLength(1));
  });

  test('sans logement ou avec plusieurs, rien n\'est proposé', () {
    final vLines = [_line('TAXE FONCIERE', -80000)];
    const vTwo = RentalData(
      units: [
        RentalUnit(id: 'a', name: 'A'),
        RentalUnit(id: 'b', name: 'B'),
      ],
    );

    expect(matchRentalExpenses(vLines, const RentalData()), isEmpty);
    expect(matchRentalExpenses(vLines, vTwo), isEmpty);
  });
}
