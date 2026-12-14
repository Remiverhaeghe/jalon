import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/inventory.dart';
import 'package:jalon/logic/item.dart';

JalonItem appliance(String pId, DateTime pBought, {int? price, bool stopped = false}) => JalonItem(
  id: pId,
  family: DueFamily.warranty,
  name: 'Appareil $pId',
  purchased: pBought,
  warrantyMonths: 24,
  amountCents: price,
  stopped: stopped,
);

void main() {
  final vNow = DateTime(2026, 12, 6);

  test('les appareils se rangent du plus ancien au plus récent avec leur âge', () {
    final vRows = inventory(
      [
        appliance('neuf', DateTime(2026, 3, 1), price: 40000),
        appliance('vieux', DateTime(2014, 12, 7), price: 60000),
        appliance('mi', DateTime(2020, 12, 6)),
      ],
      vNow,
      pMinYears: 10,
    );

    expect([for (final vRow in vRows) vRow.item.id], ['vieux', 'mi', 'neuf']);
    expect([for (final vRow in vRows) vRow.years], [11, 6, 0]);
    expect([for (final vRow in vRows) vRow.old], [true, false, false]);
  });

  test('l\'anniversaire d\'achat pas encore atteint ne compte pas l\'année', () {
    final vRows = inventory([appliance('a', DateTime(2016, 12, 7))], vNow, pMinYears: 10);

    expect(vRows.single.years, 9);
    expect(vRows.single.old, isFalse);
  });

  test('le total ignore les appareils sans prix, et les garanties arrêtées sont écartées', () {
    final vRows = inventory(
      [
        appliance('a', DateTime(2020, 1, 1), price: 10000),
        appliance('b', DateTime(2021, 1, 1), price: 25000),
        appliance('c', DateTime(2021, 1, 1)),
        appliance('d', DateTime(2021, 1, 1), price: 99900, stopped: true),
      ],
      vNow,
      pMinYears: 10,
    );

    expect(vRows, hasLength(3));
    expect(inventoryTotalCents(vRows), 35000);
  });

  test('une date d\'achat dans le futur donne zéro an', () {
    expect(inventory([appliance('a', DateTime(2027, 5, 1))], vNow, pMinYears: 10).single.years, 0);
  });
}
