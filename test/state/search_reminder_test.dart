import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/payslips.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/search_reminder.dart';
import 'package:jalon/storage/item_store.dart';

import '../support/fakes.dart';

List<PayslipFacts> _flat({int? lastBase}) => [
  for (var vIndex = 0; vIndex < 31; vIndex++)
    PayslipFacts(
      period: DateTime(2024 + (5 + vIndex) ~/ 12, (5 + vIndex) % 12 + 1),
      baseCents: vIndex == 30 && lastBase != null ? lastBase : 200000,
      grossCents: (vIndex == 30 && lastBase != null ? lastBase : 200000) + 100000,
    ),
];

void main() {
  final vNow = DateTime(2026, 12, 15);

  Future<ItemsController> items() async {
    final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
    await vItems.load();

    return vItems;
  }

  Future<bool> run(
    ItemsController pItems,
    List<PayslipFacts> pSlips, {
    List<Future<void> Function()>? pUndo,
  }) => fillSearchReminder(
    pItems: pItems,
    pOwnerId: '',
    pSlips: pSlips,
    pJob: null,
    pActivityPercent: 100,
    pNow: vNow,
    pName: () => 'Regarder les offres',
    pUndo: pUndo,
  );

  test('trois mois de signaux posent un rappel, une seule fois par trimestre', () async {
    final vItems = await items();
    final vUndo = <Future<void> Function()>[];

    expect(await run(vItems, _flat(), pUndo: vUndo), isTrue);
    expect(vItems.allItems.single.id, 'search-me-2026-3');
    expect(vItems.allItems.single.name, 'Regarder les offres');
    expect(await run(vItems, _flat()), isFalse);
    expect(vItems.allItems, hasLength(1));

    await vUndo.single();
    expect(vItems.allItems, isEmpty);
  });

  test('une hausse éteint les signaux et arrête le rappel', () async {
    final vItems = await items();
    await run(vItems, _flat());
    final vUndo = <Future<void> Function()>[];

    expect(await run(vItems, _flat(lastBase: 220000), pUndo: vUndo), isTrue);
    expect(vItems.allItems.single.stopped, isTrue);
    expect(await run(vItems, _flat(lastBase: 220000)), isFalse);

    await vUndo.single();
    expect(vItems.allItems.single.stopped, isFalse);
  });

  test('sans signal ni rappel, rien ne se passe', () async {
    final vItems = await items();

    expect(await run(vItems, _flat(lastBase: 220000)), isFalse);
    expect(vItems.allItems, isEmpty);
  });
}
