import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/agenda.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/filter.dart';
import 'package:jalon/logic/item.dart';

import '../support/fakes.dart';

void main() {
  final vSub = sampleSubscription();
  final vUpkeep = sampleUpkeep();
  final vWarranty = JalonItem(
    id: 'w',
    family: DueFamily.warranty,
    name: 'Lave-linge test',
    note: 'Facture dans le classeur bleu',
    purchased: DateTime(2025, 12, 20),
    warrantyMonths: 12,
  );

  test('sans filtre tout correspond', () {
    expect(matchesFilter(vSub), isTrue);
    expect(matchesFilter(vUpkeep, pQuery: '   '), isTrue);
  });

  test('la famille restreint, toutes les familles quand elle est nulle', () {
    expect(matchesFilter(vSub, pFamily: DueFamily.subscription), isTrue);
    expect(matchesFilter(vSub, pFamily: DueFamily.upkeep), isFalse);
  });

  test('la recherche regarde le nom et la note, sans majuscules', () {
    expect(matchesFilter(vSub, pQuery: 'STREAMING'), isTrue);
    expect(matchesFilter(vWarranty, pQuery: 'classeur'), isTrue);
    expect(matchesFilter(vSub, pQuery: 'classeur'), isFalse);
    expect(matchesFilter(vSub, pQuery: '  streaming  '), isTrue);
  });

  test('famille et recherche se cumulent', () {
    expect(matchesFilter(vWarranty, pFamily: DueFamily.warranty, pQuery: 'lave'), isTrue);
    expect(matchesFilter(vWarranty, pFamily: DueFamily.upkeep, pQuery: 'lave'), isFalse);
  });

  test('filterEvents et filterItems gardent l\'ordre', () {
    final vEvents = [
      DueEvent(item: vSub, kind: DueKind.renewal, date: DateTime(2026, 12, 20)),
      DueEvent(item: vUpkeep, kind: DueKind.maintenance, date: DateTime(2026, 12, 1)),
    ];

    expect(filterEvents(vEvents, pFamily: DueFamily.upkeep).single.item.id, 'u');
    expect(filterEvents(vEvents), hasLength(2));
    expect(filterItems([vSub, vUpkeep, vWarranty], pQuery: 'test').map((pItem) => pItem.id), [
      'a',
      'u',
      'w',
    ]);
    expect(filterItems([vSub, vUpkeep], pQuery: 'chaudière').single.id, 'u');
  });
}
