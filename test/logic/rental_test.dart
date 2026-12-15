import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/rental_tax.dart';

const _vide = RentalUnit(id: 'v', name: 'Studio fictif');
const _vide2 = RentalUnit(id: 'w', name: 'T2 fictif');
const _meuble = RentalUnit(id: 'm', name: 'Meublé fictif', kind: RentalKind.furnished);

RentalExpense _spend(String pUnit, RentalExpenseKind pKind, int pEuros, {int pYear = 2025}) =>
    RentalExpense(
      id: '$pUnit-${pKind.name}-$pEuros-$pYear',
      unitId: pUnit,
      kind: pKind,
      amountCents: pEuros * 100,
      paidOn: DateTime(pYear, 6, 1),
    );

RentalData _data(List<RentalExpense> pExpenses, {Map<String, int> pRents = const {}}) {
  var vData = const RentalData(units: [_vide, _vide2, _meuble]).copyWith(expenses: pExpenses);
  for (final vEntry in pRents.entries) {
    vData = vData.withRent(vEntry.key, 2025, vEntry.value * 100);
  }

  return vData;
}

void main() {
  group('location vide, lignes de la 2044', () {
    test('chaque dépense va sur sa ligne, l\'année de son paiement', () {
      final vReturn = foncierReturn(
        _data(
          [
            _spend('v', RentalExpenseKind.repair, 800),
            _spend('w', RentalExpenseKind.improvement, 1200),
            _spend('v', RentalExpenseKind.energyRenovation, 3000),
            _spend('v', RentalExpenseKind.enlargement, 9000),
            _spend('w', RentalExpenseKind.tenantCharge, 150),
            _spend('v', RentalExpenseKind.insurance, 200),
            _spend('v', RentalExpenseKind.propertyTax, 900),
            _spend('w', RentalExpenseKind.management, 300),
            _spend('w', RentalExpenseKind.coproProvision, 600),
            _spend('v', RentalExpenseKind.loanInterest, 1000),
            _spend('v', RentalExpenseKind.repair, 5000, pYear: 2024),
            _spend('m', RentalExpenseKind.repair, 400),
          ],
          pRents: {'v': 7200, 'w': 6000, 'm': 9000},
        ),
        2025,
      );

      expect(vReturn.rents, 1320000);
      expect(vReturn.works, 200000);
      expect(vReturn.energyWorks, 300000);
      expect(vReturn.notDeductible, 915000);
      expect(vReturn.insurance, 20000);
      expect(vReturn.propertyTax, 90000);
      expect(vReturn.management, 30000);
      expect(vReturn.flatManagement, 4000);
      expect(vReturn.coproProvisions, 60000);
      expect(vReturn.interest, 100000);
      expect(vReturn.charges, 704000);
      expect(vReturn.result, 1320000 - 704000 - 100000);
      expect(vReturn.realTaxable, 516000);
      expect(vReturn.globalDeficit, 0);
      expect(vReturn.carriedDeficit, 0);
    });

    test('le forfait de 20 € ne compte que les logements loués dans l\'année', () {
      expect(foncierReturn(_data(const [], pRents: {'v': 100}), 2025).flatManagement, 2000);
      expect(foncierReturn(_data(const []), 2025).flatManagement, 0);
    });

    test('micro-foncier : 70 % des loyers, jusqu\'à 15 000 €', () {
      final vSmall = foncierReturn(_data(const [], pRents: {'v': 7200}), 2025);
      expect(vSmall.microAllowed, isTrue);
      expect(vSmall.microTaxable, 504000);

      final vLimit = foncierReturn(_data(const [], pRents: {'v': 15000}), 2025);
      expect(vLimit.microAllowed, isTrue);
      final vOver = foncierReturn(_data(const [], pRents: {'v': 15001}), 2025);
      expect(vOver.microAllowed, isFalse);
      expect(vOver.realIsBetter, isTrue);
      expect(foncierReturn(_data(const []), 2025).microAllowed, isFalse);
    });

    test('peu de dépenses : le micro-foncier reste meilleur', () {
      final vReturn = foncierReturn(
        _data([_spend('v', RentalExpenseKind.repair, 500)], pRents: {'v': 7200}),
        2025,
      );

      expect(vReturn.realEffect, 7200 * 100 - 50000 - 2000);
      expect(vReturn.realIsBetter, isFalse);
    });

    test('gros travaux : déficit imputé sur le revenu global jusqu\'à 10 700 €', () {
      final vReturn = foncierReturn(
        _data(
          [
            _spend('v', RentalExpenseKind.repair, 20000),
            _spend('v', RentalExpenseKind.loanInterest, 2000),
          ],
          pRents: {'v': 5000},
        ),
        2025,
      );

      expect(vReturn.result, 500000 - 2002000 - 200000);
      expect(vReturn.globalDeficit, 1070000);
      expect(vReturn.carriedDeficit, 1700000 + 2000 - 1070000);
      expect(vReturn.realTaxable, 0);
      expect(vReturn.realEffect, -1070000);
      expect(vReturn.realIsBetter, isTrue);
    });

    test('des intérêts plus grands que les loyers ne passent que dans le report', () {
      final vReturn = foncierReturn(
        _data(
          [
            _spend('v', RentalExpenseKind.loanInterest, 3000),
            _spend('v', RentalExpenseKind.repair, 5000),
          ],
          pRents: {'v': 1000},
        ),
        2025,
      );

      expect(vReturn.globalDeficit, 500000 + 2000);
      expect(vReturn.carriedDeficit, 200000);
    });

    test('une rénovation énergétique relève le plafond, jusqu\'à 21 400 €', () {
      RentalData big(int pEnergy, int pYear) => const RentalData(units: [_vide])
          .withRent('v', pYear, 100000)
          .copyWith(
            expenses: [
              _spend('v', RentalExpenseKind.repair, 15000, pYear: pYear),
              _spend('v', RentalExpenseKind.energyRenovation, pEnergy, pYear: pYear),
            ],
          );

      expect(foncierReturn(big(5000, 2025), 2025).deficitCap, 1570000);
      expect(foncierReturn(big(5000, 2025), 2025).globalDeficit, 1570000);
      expect(foncierReturn(big(20000, 2027), 2027).deficitCap, 2140000);
      expect(foncierReturn(big(5000, 2022), 2022).deficitCap, 1070000);
      expect(foncierReturn(big(5000, 2028), 2028).deficitCap, 1070000);
    });
  });

  group('location meublée', () {
    test('ce qui se déduit tout de suite, ce qui s\'amortit, ce qui ne compte pas', () {
      final vReturn = furnishedReturn(
        _data(
          [
            _spend('m', RentalExpenseKind.repair, 400),
            _spend('m', RentalExpenseKind.insurance, 150),
            _spend('m', RentalExpenseKind.improvement, 6000),
            _spend('m', RentalExpenseKind.energyRenovation, 2000),
            _spend('m', RentalExpenseKind.enlargement, 1000),
            _spend('m', RentalExpenseKind.tenantCharge, 80),
            _spend('m', RentalExpenseKind.propertyTax, 700),
            _spend('m', RentalExpenseKind.management, 100),
            _spend('m', RentalExpenseKind.coproProvision, 300),
            _spend('m', RentalExpenseKind.loanInterest, 900),
            _spend('v', RentalExpenseKind.repair, 999),
          ],
          pRents: {'m': 9000},
        ),
        2025,
      );

      expect(vReturn.rents, 900000);
      expect(vReturn.deductibleNow, 255000);
      expect(vReturn.toDepreciate, 900000);
      expect(vReturn.notDeductible, 8000);
      expect(vReturn.microAllowed, isTrue);
      expect(vReturn.microTaxable, 450000);
    });

    test('micro-BIC jusqu\'à 77 700 € de recettes', () {
      RentalData rents(int pEuros) =>
          const RentalData(units: [_meuble]).withRent('m', 2025, pEuros * 100);

      expect(furnishedReturn(rents(77700), 2025).microAllowed, isTrue);
      expect(furnishedReturn(rents(77701), 2025).microAllowed, isFalse);
      expect(furnishedReturn(const RentalData(units: [_meuble]), 2025).microAllowed, isFalse);
    });
  });

  test('les travaux d\'un logement : déductibles ou non', () {
    final vWorks = unitWorks(
      _data([
        _spend('v', RentalExpenseKind.repair, 800),
        _spend('v', RentalExpenseKind.improvement, 200),
        _spend('v', RentalExpenseKind.tenantCharge, 50),
        _spend('v', RentalExpenseKind.enlargement, 4000),
        _spend('v', RentalExpenseKind.insurance, 300),
      ]),
      _vide,
      2025,
    );

    expect(vWorks.deductible, 100000);
    expect(vWorks.notDeductible, 405000);
  });

  group('données', () {
    test('se relisent depuis le JSON, entrées abîmées ignorées', () {
      final vData = _data(
        [_spend('v', RentalExpenseKind.repair, 800).copyWithLabel('Chaudière')],
        pRents: {'v': 7200},
      );
      final vJson = vData.toJson();
      vJson['units'] = <Object?>[
        ...vJson['units']! as List,
        {'id': 3},
      ];
      vJson['expenses'] = <Object?>[...vJson['expenses']! as List, 'abîmé'];
      vJson['rents'] = <Object?>[
        ...vJson['rents']! as List,
        {'unit': 'v'},
      ];

      final vBack = RentalData.fromJson(vJson);

      expect(vBack.units.map((pUnit) => pUnit.kind), [
        RentalKind.unfurnished,
        RentalKind.unfurnished,
        RentalKind.furnished,
      ]);
      expect(vBack.expenses.single.label, 'Chaudière');
      expect(vBack.expenses.single.paidOn, DateTime(2025, 6));
      expect(vBack.rentOf('v', 2025), 720000);
      expect(RentalData.fromJson('rien').units, isEmpty);
      expect(
        RentalUnit.fromJson({'id': 'x', 'name': 'X', 'kind': 'inconnu'})!.kind,
        RentalKind.unfurnished,
      );
      expect(RentalExpense.fromJson({'id': 'x'}), isNull);
    });

    test('ajouter, remplacer et retirer', () {
      var vData = const RentalData()
          .withUnit(_vide)
          .withUnit(const RentalUnit(id: 'v', name: 'Studio renommé'))
          .withRent('v', 2025, 100)
          .withRent('v', 2024, 50)
          .withExpense(_spend('v', RentalExpenseKind.repair, 10));

      expect(vData.units.single.name, 'Studio renommé');
      expect(vData.years, [2025, 2024]);
      vData = vData.withRent('v', 2025, 0);
      expect(vData.rentOf('v', 2025), 0);
      expect(vData.withoutExpense(vData.expenses.single.id).expenses, isEmpty);

      final vEmpty = vData.withoutUnit('v');
      expect(vEmpty.units, isEmpty);
      expect(vEmpty.expenses, isEmpty);
      expect(vEmpty.rents, isEmpty);
    });

    test('les dépenses d\'une année sont rangées par date', () {
      final vData = const RentalData(units: [_vide]).copyWith(
        expenses: [
          RentalExpense(
            id: 'b',
            unitId: 'v',
            kind: RentalExpenseKind.repair,
            amountCents: 1,
            paidOn: DateTime(2025, 9),
          ),
          RentalExpense(
            id: 'a',
            unitId: 'v',
            kind: RentalExpenseKind.repair,
            amountCents: 1,
            paidOn: DateTime(2025, 2),
          ),
        ],
      );

      expect(vData.expensesOf('v', 2025).map((pExpense) => pExpense.id), ['a', 'b']);
      expect(RentalExpenseKind.insurance.isWork, isFalse);
      expect(RentalExpenseKind.tenantCharge.isWork, isTrue);
    });
  });
}

extension on RentalExpense {
  RentalExpense copyWithLabel(String pLabel) => RentalExpense(
    id: id,
    unitId: unitId,
    kind: kind,
    amountCents: amountCents,
    paidOn: paidOn,
    label: pLabel,
  );
}
