import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/payslips.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/leave_reminder.dart';
import 'package:jalon/storage/item_store.dart';

import '../support/fakes.dart';

PayslipFacts _slip(int pPrevCenti, {int pYear = 2026, int pMonth = 11}) =>
    PayslipFacts(period: DateTime(pYear, pMonth), leavePrevBalance: pPrevCenti);

void main() {
  Future<ItemsController> items() async {
    final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
    await vItems.load();

    return vItems;
  }

  String name(DateTime pEnd) => 'Congés avant le ${pEnd.day}/${pEnd.month}/${pEnd.year}';

  test('un solde N-1 pose un rappel au 31 mai, une seule fois', () async {
    final vItems = await items();
    final vUndo = <Future<void> Function()>[];

    expect(
      await fillLeaveReminder(
        pItems: vItems,
        pOwnerId: '',
        pSlip: _slip(450),
        pName: name,
        pUndo: vUndo,
      ),
      isTrue,
    );
    expect(vItems.allItems.single.id, 'leave-me-2027');
    expect(vItems.allItems.single.name, 'Congés avant le 31/5/2027');
    expect(
      await fillLeaveReminder(pItems: vItems, pOwnerId: '', pSlip: _slip(300), pName: name),
      isFalse,
    );
    expect(vItems.allItems, hasLength(1));

    await vUndo.single();
    expect(vItems.allItems, isEmpty);
  });

  test('un solde à zéro arrête le rappel, sans solde lu rien ne se passe', () async {
    final vItems = await items();
    await fillLeaveReminder(pItems: vItems, pOwnerId: 'p1', pSlip: _slip(450), pName: name);
    final vUndo = <Future<void> Function()>[];

    expect(
      await fillLeaveReminder(
        pItems: vItems,
        pOwnerId: 'p1',
        pSlip: _slip(0, pMonth: 12),
        pName: name,
        pUndo: vUndo,
      ),
      isTrue,
    );
    expect(vItems.allItems.single.id, 'leave-p1-2027');
    expect(vItems.allItems.single.stopped, isTrue);

    await vUndo.single();
    expect(vItems.allItems.single.stopped, isFalse);
    expect(
      await fillLeaveReminder(
        pItems: vItems,
        pOwnerId: 'p1',
        pSlip: PayslipFacts(period: DateTime(2026, 11)),
        pName: name,
      ),
      isFalse,
    );
  });
}
