import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/tax_installment.dart';

void main() {
  RentalData data({
    RentalKind kind = RentalKind.unfurnished,
    int rent2025 = 600000,
    int rent2026 = 0,
  }) => RentalData(
    units: [RentalUnit(id: 'u', name: 'Studio fictif', kind: kind)],
    rents: [
      if (rent2025 > 0) RentalRent(unitId: 'u', year: 2025, cents: rent2025),
      if (rent2026 > 0) RentalRent(unitId: 'u', year: 2026, cents: rent2026),
    ],
  );

  test('location vide : le micro-foncier garde 70 % des loyers sans charges', () {
    expect(rentalTaxableBase(data(), 2025), 420000);
  });

  test('location vide avec de grosses charges : le réel est retenu', () {
    final vData = RentalData(
      units: const [RentalUnit(id: 'u', name: 'Studio fictif')],
      rents: const [RentalRent(unitId: 'u', year: 2025, cents: 600000)],
      expenses: [
        RentalExpense(
          id: 'e',
          unitId: 'u',
          kind: RentalExpenseKind.repair,
          amountCents: 500000,
          paidOn: DateTime(2025, 5, 1),
        ),
      ],
    );

    expect(rentalTaxableBase(vData, 2025), 600000 - 500000 - 2000);
  });

  test('meublé : la moitié des recettes au micro-BIC, rien au-delà du plafond', () {
    expect(rentalTaxableBase(data(kind: RentalKind.furnished), 2025), 300000);
    expect(rentalTaxableBase(data(kind: RentalKind.furnished, rent2025: 8000000), 2025), 0);
  });

  test('sans logement, la base est nulle', () {
    expect(rentalTaxableBase(const RentalData(), 2025), 0);
  });

  test('l\'année de référence est l\'année d\'avant quand elle a des loyers', () {
    expect(referenceYear(data(), 2026), 2025);
    expect(referenceYear(data(rent2025: 0, rent2026: 100000), 2026), 2026);
    expect(referenceYear(const RentalData(), 2026), 2026);
  });

  test('l\'acompte estimé est la base fois le taux, divisée par douze', () {
    expect(installmentEstimate(420000, 12), 4200);
    expect(installmentEstimate(420000, 0), 0);
    expect(installmentEstimate(0, 12), 0);
    expect(installmentEstimate(100000, 17.5), 1458);
  });
  test('une part des loyers peut être taxée au taux du conjoint', () {
    expect(
      installmentEstimate(1200000, 10, pSpouseRate: 20, pSpouseSharePercent: 50),
      15000,
    );
    expect(installmentEstimate(1200000, 10, pSpouseRate: 20), 10000);
    expect(installmentEstimate(1200000, 0, pSpouseRate: 20, pSpouseSharePercent: 100), 20000);
    expect(installmentEstimate(1200000, 10, pSpouseRate: 20, pSpouseSharePercent: 250), 20000);
    expect(installmentEstimate(1200000, 0, pSpouseRate: 0, pSpouseSharePercent: 50), 0);
  });
}
