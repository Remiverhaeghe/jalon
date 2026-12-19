import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/upkeep_shopping.dart';

import '../support/fakes.dart';

JalonItem upkeep(String pId, String pSupplies, DateTime pDone, {bool pStopped = false}) =>
    JalonItem(
      id: pId,
      family: DueFamily.upkeep,
      name: 'Entretien $pId',
      remindDays: const [7],
      everyMonths: 12,
      supplies: pSupplies,
      stopped: pStopped,
      history: [DoneEntry(date: pDone)],
    );

void main() {
  test('les lignes vides et les doublons sont écartés', () {
    expect(supplyLines('Filtre\n\n filtre \r\nAmpoule'), ['Filtre', 'Ampoule']);
    expect(supplyLines('  '), isEmpty);
  });

  test(
    'seuls les entretiens proches avec des fournitures sont listés, du plus proche au plus loin',
    () {
      final vLate = upkeep('a', 'Filtre', DateTime(2025, 11, 1));
      final vSoon = upkeep('b', 'Ampoule\nVis', DateTime(2025, 12, 20));
      final vFar = upkeep('c', 'Joint', DateTime(2026, 6, 1));
      final vNone = upkeep('d', '', DateTime(2025, 12, 20));
      final vStopped = upkeep('e', 'Cire', DateTime(2025, 12, 20), pStopped: true);

      final vList = shoppingList([
        vFar,
        vSoon,
        vNone,
        vStopped,
        vLate,
        sampleSubscription(),
      ], fixedNow);

      expect(vList.map((pGroup) => pGroup.item.id), ['a', 'b']);
      expect(vList.first.isLate(fixedNow), isTrue);
      expect(vList.last.isLate(fixedNow), isFalse);
      expect(vList.last.supplies, ['Ampoule', 'Vis']);
    },
  );

  test('l\'horizon se règle', () {
    final vFar = upkeep('c', 'Joint', DateTime(2026, 1, 20));

    expect(shoppingList([vFar], fixedNow), hasLength(1));
    expect(shoppingList([vFar], fixedNow, pHorizonDays: 5), isEmpty);
  });

  test('le texte à copier met un titre par entretien', () {
    final vList = shoppingList([upkeep('b', 'Ampoule\nVis', DateTime(2025, 12, 20))], fixedNow);

    expect(shoppingText(vList), 'Entretien b\n- Ampoule\n- Vis');
  });

  test('les fournitures passent par le JSON', () {
    final vItem = upkeep('b', 'Ampoule', DateTime(2025, 12, 20));

    expect(JalonItem.fromJson(vItem.toJson())?.supplies, 'Ampoule');
    expect(JalonItem.fromJson(upkeep('c', '', DateTime(2025, 1, 1)).toJson())?.supplies, '');
  });
}
