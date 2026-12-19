import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/property_tax.dart';
import 'package:jalon/logic/rental.dart';

RentalExpense tax(String pId, int pCents, int pYear, {RentalExpenseKind kind = RentalExpenseKind.propertyTax}) =>
    RentalExpense(
      id: pId,
      unitId: 'u',
      kind: kind,
      amountCents: pCents,
      paidOn: DateTime(pYear, 10, 15),
    );

void main() {
  const vUnit = RentalUnit(id: 'u', name: 'Logement test');

  test('la hausse et la part des loyers se calculent', () {
    final vData = RentalData(
      units: const [vUnit],
      expenses: [tax('a', 100000, 2025), tax('b', 110000, 2026)],
      rents: const [RentalRent(unitId: 'u', year: 2026, cents: 1100000)],
    );
    final vSummary = propertyTaxOf(vData, vUnit, 2026);

    expect(vSummary.cents, 110000);
    expect(vSummary.previousCents, 100000);
    expect(vSummary.change, closeTo(0.1, 1e-9));
    expect(vSummary.rentShare, closeTo(0.1, 1e-9));
    expect(vSummary.missing, isFalse);
    expect(vSummary.isEmpty, isFalse);
  });

  test('plusieurs lignes d\'une année s\'additionnent, les autres natures sont ignorées', () {
    final vData = RentalData(
      units: const [vUnit],
      expenses: [
        tax('a', 60000, 2026),
        tax('b', 40000, 2026),
        tax('c', 99999, 2026, kind: RentalExpenseKind.insurance),
      ],
    );

    expect(propertyTaxOf(vData, vUnit, 2026).cents, 100000);
  });

  test('une taxe de l\'an dernier non saisie est signalée', () {
    final vData = RentalData(units: const [vUnit], expenses: [tax('a', 100000, 2025)]);
    final vSummary = propertyTaxOf(vData, vUnit, 2026);

    expect(vSummary.missing, isTrue);
    expect(vSummary.change, isNull);
    expect(vSummary.rentShare, isNull);
  });

  test('sans aucune taxe, rien à dire', () {
    final vSummary = propertyTaxOf(RentalData(units: const [vUnit]), vUnit, 2026);

    expect(vSummary.isEmpty, isTrue);
    expect(vSummary.missing, isFalse);
  });
}
