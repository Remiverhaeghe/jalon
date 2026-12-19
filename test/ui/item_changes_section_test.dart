import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/ui/item_changes_section.dart';

import '../support/localized.dart';

JalonItem _item(List<ItemChange> pChanges) => JalonItem(
  id: 'a',
  family: DueFamily.subscription,
  name: 'Box',
  amountCents: 2499,
  period: BillingPeriod.monthly,
  changes: pChanges,
);

void main() {
  testWidgets('rien à montrer sans modification', (pTester) async {
    await pTester.pumpWidget(localized(Scaffold(body: ItemChangesSection(item: _item(const [])))));

    expect(find.byKey(const Key('detail-changes')), findsNothing);
  });

  testWidgets('le plus récent en haut, avec ses valeurs écrites comme sur la fiche', (
    pTester,
  ) async {
    final vItem = _item([
      ItemChange(
        date: DateTime(2026, 11, 3),
        kind: ItemChangeKind.amount,
        from: '1999',
        to: '2499',
      ),
      ItemChange(date: DateTime(2026, 12, 5), kind: ItemChangeKind.notice, to: '30'),
      ItemChange(
        date: DateTime(2026, 12, 6),
        kind: ItemChangeKind.stopped,
        from: 'false',
        to: 'true',
      ),
    ]);
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: SingleChildScrollView(child: ItemChangesSection(item: vItem)),
        ),
      ),
    );

    expect(find.text('Modifications (3)'), findsOneWidget);
    await pTester.tap(find.byKey(const Key('detail-changes')));
    await pTester.pumpAndSettle();

    expect(find.text('19,99\u00a0€ → 24,99\u00a0€'), findsOneWidget);
    expect(find.text('aucun → 30 j'), findsOneWidget);
    expect(find.text('Actif → Arrêté'), findsOneWidget);
    // Le plus récent d'abord
    final vFirst = pTester.getTopLeft(find.byKey(const Key('change-stopped-2026-12-06')));
    final vLast = pTester.getTopLeft(find.byKey(const Key('change-amount-2026-11-03')));
    expect(vFirst.dy, lessThan(vLast.dy));
  });

  testWidgets('chaque sorte de valeur se lit : période, date, rythme, kilométrage', (
    pTester,
  ) async {
    final vItem = _item([
      ItemChange(
        date: DateTime(2026, 12, 1),
        kind: ItemChangeKind.period,
        from: 'monthly',
        to: 'yearly',
      ),
      ItemChange(date: DateTime(2026, 12, 2), kind: ItemChangeKind.renewal, to: '2027-01-05'),
      ItemChange(
        date: DateTime(2026, 12, 3),
        kind: ItemChangeKind.everyMonths,
        from: '12',
        to: '24',
      ),
      ItemChange(date: DateTime(2026, 12, 4), kind: ItemChangeKind.everyKm, from: '15000'),
      ItemChange(date: DateTime(2026, 12, 5), kind: ItemChangeKind.name, from: 'A', to: 'B'),
      ItemChange(date: DateTime(2026, 12, 6), kind: ItemChangeKind.paused, to: 'n\'importe quoi'),
      ItemChange(date: DateTime(2026, 12, 7), kind: ItemChangeKind.amount, to: 'x'),
    ]);
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: SingleChildScrollView(child: ItemChangesSection(item: vItem)),
        ),
      ),
    );
    await pTester.tap(find.byKey(const Key('detail-changes')));
    await pTester.pumpAndSettle();

    expect(find.text('Chaque mois → Chaque année'), findsOneWidget);
    expect(find.text('12 mois → 24 mois'), findsOneWidget);
    expect(find.text('A → B'), findsOneWidget);
    expect(find.textContaining('km → aucun'), findsOneWidget);
    expect(find.text('aucun → n\'importe quoi'), findsOneWidget);
    expect(find.text('aucun → x'), findsOneWidget);
  });
}
