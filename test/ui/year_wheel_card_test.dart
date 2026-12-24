import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/file_sharer.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/analysis_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

JalonItem _insurance(String pId, DateTime pRenewal) => JalonItem(
  id: pId,
  family: DueFamily.subscription,
  name: 'Assurance fictive',
  amountCents: 60000,
  period: BillingPeriod.yearly,
  renewal: pRenewal,
);

Future<void> _open(WidgetTester pTester, List<JalonItem> pItems) async {
  final vItems = ItemsController(MemoryItemStore(pItems), clock: () => fixedNow);
  await vItems.load();
  await pTester.pumpWidget(
    localized(AnalysisScreen(items: vItems, settings: SettingsController(MemorySettingsStore()))),
  );
  await pTester.pumpAndSettle();
}

void main() {
  testWidgets('une grosse dépense à venir donne une roue avec le reste à payer', (pTester) async {
    await _open(pTester, [_insurance('a', DateTime(fixedNow.year, fixedNow.month, 28))]);

    expect(find.byKey(const Key('year-wheel')), findsOneWidget);
    expect(find.byKey(const Key('year-wheel-coming')), findsOneWidget);
  });

  testWidgets('sans grosse dépense, pas de roue', (pTester) async {
    await _open(pTester, const []);

    expect(find.byKey(const Key('year-wheel')), findsNothing);
  });

  testWidgets('toucher la roue ouvre le budget de l\'année', (pTester) async {
    await _open(pTester, [_insurance('a', DateTime(fixedNow.year, fixedNow.month, 28))]);
    await pTester.tap(find.byKey(const Key('year-wheel')));
    await pTester.pumpAndSettle();

    expect(find.text('Budget de l\'année'), findsWidgets);
    expect(find.byKey(const Key('year-wheel')), findsNothing);
  });

  testWidgets('le PDF de la roue se partage avec le payé, le reste et les dépenses', (
    pTester,
  ) async {
    final vSharer = MemoryFileSharer();
    final vItems = ItemsController(
      MemoryItemStore([_insurance('a', DateTime(fixedNow.year, fixedNow.month, 28))]),
      clock: () => fixedNow,
    );
    await vItems.load();
    await pTester.pumpWidget(
      localized(
        AnalysisScreen(
          items: vItems,
          settings: SettingsController(MemorySettingsStore()),
          sharer: vSharer,
        ),
      ),
    );
    await pTester.pumpAndSettle();
    await pTester.runAsync(() async {
      await pTester.tap(find.byKey(const Key('year-wheel-share')));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await pTester.pump();

    expect(vSharer.sharedBytes.single.name, 'jalon-budget-${fixedNow.year}.pdf');
    expect(vSharer.sharedBytes.single.mime, 'application/pdf');
  });
}
