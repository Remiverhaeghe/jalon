import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/home_cost.dart';
import 'package:jalon/logic/item.dart';

void main() {
  final vNow = DateTime(2026, 12, 6);
  final vItems = [
    const JalonItem(
      id: 'a',
      family: DueFamily.subscription,
      name: 'Assurance test',
      group: 'Maison test',
      amountCents: 10000,
      period: BillingPeriod.yearly,
    ),
    JalonItem(
      id: 'b',
      family: DueFamily.upkeep,
      name: 'Chaudière test',
      group: 'Maison test',
      everyMonths: 12,
      history: [DoneEntry(date: DateTime(2026, 1, 5), costCents: 20000)],
    ),
    JalonItem(
      id: 'c',
      family: DueFamily.warranty,
      name: 'Four test',
      group: 'Maison test',
      purchased: DateTime(2014, 6, 1),
      warrantyMonths: 24,
    ),
    JalonItem(
      id: 'd',
      family: DueFamily.warranty,
      name: 'Lave-linge test',
      group: 'Maison test',
      purchased: DateTime(2017, 12, 20),
      warrantyMonths: 24,
    ),
  ];
  const vWorks = [
    HomeWork(id: 'w1', name: 'Toiture test', year: 2028, estimateCents: 800000),
    HomeWork(id: 'w2', name: 'Fenêtres test', year: 2025, estimateCents: 100000),
  ];

  test('chaque année cumule ce qui revient et les travaux prévus', () {
    final vYears = homeYears(vItems, vWorks, 'Maison test', vNow);

    expect(vYears.map((pYear) => pYear.year), [2026, 2027, 2028, 2029, 2030]);
    expect(vYears.first.recurringCents, 30000);
    expect(vYears.first.worksCents, 100000);
    expect(vYears.first.works.single.name, 'Fenêtres test');
    expect(vYears[2].worksCents, 800000);
    expect(vYears[2].totalCents, 830000);
    expect(vYears[1].worksCents, 0);
  });

  test('les équipements assez anciens sont listés du plus ancien, l\'anniversaire compte', () {
    final vAged = agedEquipment(vItems, 'Maison test', vNow, pMinYears: 8);

    expect(vAged.map((pOne) => pOne.name), ['Four test', 'Lave-linge test']);
    expect(vAged.first.years, 12);
    expect(vAged.last.years, 8);
    expect(
      agedEquipment(vItems, 'Maison test', DateTime(2026, 12, 19), pMinYears: 9),
      hasLength(1),
    );
    expect(agedEquipment(vItems, 'Autre', vNow, pMinYears: 1), isEmpty);
  });

  test('les travaux se relisent et ignorent les lignes abîmées', () {
    final vJson = worksToJson(vWorks);

    expect(worksFromJson(vJson), hasLength(2));
    expect(
      worksFromJson([
        ...vJson,
        'x',
        {'id': 'z'},
      ]),
      hasLength(2),
    );
    expect(worksFromJson(null), isEmpty);
  });

  test('coût au mètre carré : arrondi, rien sans surface', () {
    expect(costPerSquareMeterCents(1000000, 100), 10000);
    expect(costPerSquareMeterCents(100001, 3), 33334);
    expect(costPerSquareMeterCents(1000000, 0), isNull);
  });
}
