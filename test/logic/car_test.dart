import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/car.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';

void main() {
  Car car({CarFuel pFuel = CarFuel.diesel, DateTime? pCt, List<FuelFill> pFills = const []}) => Car(
    id: 'c',
    name: 'Citadine fictive',
    fuel: pFuel,
    firstRegistration: DateTime(2018, 3, 12),
    lastInspection: pCt,
    tyresOn: DateTime(2021, 5, 1),
    tyresKm: 40000,
    fills: pFills,
  );

  test('Crit\'Air suit le carburant et l\'année d\'immatriculation', () {
    expect(critAir(CarFuel.electric, DateTime(1990)), 0);
    expect(critAir(CarFuel.hybridPlugin, DateTime(2015)), 1);
    expect(critAir(CarFuel.petrol, DateTime(2011)), 1);
    expect(critAir(CarFuel.petrol, DateTime(2008)), 2);
    expect(critAir(CarFuel.petrol, DateTime(1999)), 3);
    expect(critAir(CarFuel.diesel, DateTime(2012)), 2);
    expect(critAir(CarFuel.diesel, DateTime(2007)), 3);
    expect(critAir(CarFuel.diesel, DateTime(2003)), 4);
    expect(critAir(CarFuel.diesel, DateTime(1998)), 5);
    expect(critAir(CarFuel.diesel, DateTime(1995)), isNull);
  });

  test('le contrôle technique : 4 ans puis tous les 2 ans', () {
    expect(nextInspection(car()), DateTime(2022, 3, 12));
    expect(nextInspection(car(pCt: DateTime(2026, 2, 3))), DateTime(2028, 2, 3));
  });

  test('consommation et coût au km sur les pleins, le premier servant de départ', () {
    final vStats = fuelStats(
      car(
        pFills: [
          FuelFill(date: DateTime(2026, 1, 2), km: 50000, centiliters: 4000, costCents: 7000),
          FuelFill(date: DateTime(2026, 1, 20), km: 50600, centiliters: 3600, costCents: 6300),
          FuelFill(date: DateTime(2026, 2, 8), km: 51200, centiliters: 3600, costCents: 6300),
        ],
      ),
    )!;

    expect(vStats.km, 1200);
    expect(vStats.litersPer100, 6.0);
    expect(vStats.centsPerKm, 11);
    expect(fuelStats(car()), isNull);
    expect(
      fuelStats(
        car(
          pFills: [
            FuelFill(date: DateTime(2026), km: 10, centiliters: 1, costCents: 1),
            FuelFill(date: DateTime(2026), km: 10, centiliters: 1, costCents: 1),
          ],
        ),
      ),
      isNull,
    );
  });

  test('les pneus sont à voir après 6 ans ou 40 000 km', () {
    expect(tyresDue(car(), DateTime(2026, 12)), isFalse);
    expect(tyresDue(car(), DateTime(2027, 5, 1)), isTrue);
    expect(
      tyresDue(
        car(pFills: [FuelFill(date: DateTime(2026), km: 80000, centiliters: 1, costCents: 1)]),
        DateTime(2026, 12),
      ),
      isTrue,
    );
    final vNoTyres = Car(id: 'x', name: 'x', fuel: CarFuel.gas, firstRegistration: DateTime(2020));
    expect(tyresDue(vNoTyres, DateTime(2030)), isFalse);
    expect(lastKm(vNoTyres), isNull);
  });

  test('une voiture se relit à l\'identique', () {
    final vCar = car(
      pCt: DateTime(2026, 2, 3),
      pFills: [FuelFill(date: DateTime(2026, 1, 2), km: 50000, centiliters: 4000, costCents: 7000)],
    );
    final vBack = carsFromJson(carsToJson([vCar])).single;

    expect(vBack.name, 'Citadine fictive');
    expect(vBack.lastInspection, DateTime(2026, 2, 3));
    expect(vBack.tyresKm, 40000);
    expect(vBack.fills.single.costCents, 7000);
    expect(carsFromJson('abîmé'), isEmpty);
    expect(
      carsFromJson([
        {'id': 1},
      ]),
      isEmpty,
    );
  });

  test('le coût complet au km ajoute les entretiens de la période au carburant', () {
    final vCar = car(
      pFills: [
        FuelFill(date: DateTime(2026, 1, 2), km: 50000, centiliters: 4000, costCents: 7000),
        FuelFill(date: DateTime(2026, 1, 20), km: 50600, centiliters: 3600, costCents: 6300),
        FuelFill(date: DateTime(2026, 2, 8), km: 51200, centiliters: 3600, costCents: 6300),
      ],
    );
    JalonItem upkeep(String pId, String pGroup, List<DoneEntry> pHistory) => JalonItem(
      id: pId,
      family: DueFamily.upkeep,
      name: 'Vidange',
      group: pGroup,
      history: pHistory,
    );
    final vItems = [
      upkeep('a', 'Citadine fictive', [
        DoneEntry(date: DateTime(2026, 1, 10), costCents: 8000, km: 50500),
        DoneEntry(date: DateTime(2025, 6, 1), costCents: 9000, km: 49000),
        DoneEntry(date: DateTime(2026, 1, 25), costCents: 2000),
        DoneEntry(date: DateTime(2025, 12, 1), costCents: 5000),
        DoneEntry(date: DateTime(2026, 1, 30)),
      ]),
      upkeep('b', 'Autre voiture', [
        DoneEntry(date: DateTime(2026, 1, 10), costCents: 4000, km: 50500),
      ]),
    ];

    final vTotal = totalCostPerKm(vCar, vItems)!;

    expect(vTotal.fuelCents, 12600);
    expect(vTotal.upkeepCents, 10000);
    expect(vTotal.km, 1200);
    expect(vTotal.centsPerKm, 19);
    expect(totalCostPerKm(vCar, const []), isNull);
    expect(totalCostPerKm(car(), vItems), isNull);
  });
}
