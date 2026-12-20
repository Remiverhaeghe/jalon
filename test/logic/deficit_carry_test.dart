import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/deficit_carry.dart';
import 'package:jalon/logic/rental.dart';

RentalExpense _interest(int pYear, int pCents) => RentalExpense(
  id: 'i$pYear',
  unitId: 'v',
  kind: RentalExpenseKind.loanInterest,
  amountCents: pCents,
  paidOn: DateTime(pYear, 6, 1),
);

void main() {
  const vBase = RentalData(
    units: [RentalUnit(id: 'v', name: 'Studio fictif')],
  );

  RentalData withDeficit2020() =>
      RentalData(units: vBase.units, expenses: [_interest(2020, 500000)]);

  test('les intérêts non couverts par les loyers se reportent', () {
    final vFound = carriedDeficits(withDeficit2020(), 2020);

    expect(vFound.single.year, 2020);
    expect(vFound.single.leftCents, 500000);
    expect(vFound.single.lastYear, 2030);
    expect(carriedDeficitTotal(withDeficit2020(), 2022), 500000);
  });

  test('un bénéfice foncier consomme d\'abord le déficit le plus ancien', () {
    final vData = withDeficit2020().withRent('v', 2021, 1200000);

    expect(carriedDeficits(vData, 2021), isEmpty);

    final vSmall = withDeficit2020().withRent('v', 2021, 300000);

    expect(carriedDeficitTotal(vSmall, 2021), 500000 - (300000 - 2000));
  });

  test('un déficit périmé après dix ans n\'est plus compté', () {
    expect(carriedDeficitTotal(withDeficit2020(), 2030), 500000);
    expect(carriedDeficitTotal(withDeficit2020(), 2031), 0);
  });

  test('sans déficit, rien à reporter', () {
    expect(carriedDeficits(vBase, 2026), isEmpty);
  });
}
