import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/declaration_checklist.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/rental_reminder.dart';
import 'package:jalon/logic/tax_receipts.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/tax_hub_screen.dart';
import 'package:jalon/ui/unit_year_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<SettingsController> open(WidgetTester pTester, {bool pGaps = false, DateTime? pNow}) async {
  final vItems = ItemsController(MemoryItemStore(const []), clock: () => pNow ?? fixedNow);
  await vItems.load();
  final vSettings = SettingsController(MemorySettingsStore());
  await vSettings.load();
  if (pGaps) {
    await vSettings.setRental(
      const RentalData(
        units: [RentalUnit(id: 'u', name: 'Studio')],
      ),
    );
    await vSettings.setTaxReceipts([
      TaxReceipt(
        id: 'a',
        kind: ReceiptKind.donation,
        date: DateTime(fixedNow.year - 1, 3, 1),
        cents: 1000,
      ),
    ]);
  }
  pTester.view.physicalSize = const Size(800, 2000);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(localized(TaxHubScreen(items: vItems, settings: vSettings)));
  await pTester.pumpAndSettle();

  return vSettings;
}

void main() {
  testWidgets('sans manque, l\'écran ne montre aucune alerte', (pTester) async {
    await open(pTester);

    expect(find.byKey(const Key('tax-declaration')), findsOneWidget);
    expect(find.byKey(const Key('tax-receipts')), findsOneWidget);
    expect(find.byKey(const Key('tax-budget')), findsOneWidget);
    expect(find.byKey(const Key('tax-accountant')), findsOneWidget);
    expect(find.byKey(const Key('tax-gap-rentsMissing')), findsNothing);
    expect(find.byKey(const Key('tax-gap-receiptsMissing')), findsNothing);
  });

  testWidgets('les manques de l\'année sont signalés en tête', (pTester) async {
    await open(pTester, pGaps: true);

    expect(find.byKey(const Key('tax-gap-rentsMissing')), findsOneWidget);
    expect(find.byKey(const Key('tax-gap-receiptsMissing')), findsOneWidget);
  });

  testWidgets('chaque tuile ouvre son écran', (pTester) async {
    await open(pTester);
    await pTester.tap(find.byKey(const Key('tax-declaration')));
    await pTester.pumpAndSettle();

    expect(find.text('Aide à la déclaration'), findsWidgets);
  });

  testWidgets('la date limite de déclaration apparaît à l\'approche du printemps', (pTester) async {
    await open(pTester);

    expect(find.byKey(const Key('tax-deadline')), findsNothing);

    await open(pTester, pNow: DateTime(2027, 4, 20));

    expect(find.byKey(const Key('tax-deadline')), findsOneWidget);
    expect(find.textContaining('J-'), findsOneWidget);
  });

  testWidgets('le bilan par logement s\'ouvre depuis l\'écran Impôts', (pTester) async {
    await open(pTester);
    await pTester.tap(find.byKey(const Key('tax-units')));
    await pTester.pumpAndSettle();

    expect(find.byType(UnitYearScreen), findsOneWidget);
  });

  testWidgets('toucher la date limite choisit la zone, qui se garde', (pTester) async {
    final vSettings = await open(pTester, pNow: DateTime(2027, 4, 20));

    expect(vSettings.taxZone, isNull);

    await pTester.tap(find.byKey(const Key('tax-deadline')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('rental-zone-third')));
    await pTester.pumpAndSettle();

    expect(vSettings.taxZone, DeclarationZone.third);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(
      find.text('Touchez pour choisir votre zone : la date change selon le département.'),
      findsNothing,
    );
  });

  testWidgets('la liste avant de déclarer se coche et se garde par année', (pTester) async {
    final vSettings = await open(pTester);

    expect(vSettings.declarationChecks(2026), isEmpty);

    await pTester.tap(find.byKey(const Key('tax-check-receipts')));
    await pTester.pumpAndSettle();

    expect(vSettings.declarationChecks(2026), {DeclarationStep.receipts});
    expect(vSettings.declarationChecks(2025), isEmpty);
    expect(
      pTester.widget<CheckboxListTile>(find.byKey(const Key('tax-check-receipts'))).value,
      isTrue,
    );

    await pTester.tap(find.byKey(const Key('tax-check-receipts')));
    await pTester.pumpAndSettle();

    expect(vSettings.declarationChecks(2026), isEmpty);
  });
}
