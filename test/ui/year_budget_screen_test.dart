import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/state/tax_notice_settings.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/ui/year_budget_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

JalonItem insurance() => JalonItem(
  id: 'ins',
  family: DueFamily.subscription,
  name: 'Assurance habitation',
  amountCents: 60000,
  period: BillingPeriod.yearly,
  renewal: DateTime(2026, 12, 20),
);

Future<void> open(WidgetTester pTester, List<JalonItem> pItems) async {
  final vItems = ItemsController(MemoryItemStore(pItems), clock: () => fixedNow);
  await vItems.load();
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(localized(YearBudgetScreen(items: vItems)));
  await pTester.pumpAndSettle();
}

void main() {
  testWidgets('sans grosse dépense, l\'écran explique d\'où elles viennent', (pTester) async {
    await open(pTester, [sampleSubscription()]);

    expect(find.textContaining('Aucune grosse dépense'), findsOneWidget);
    expect(find.byKey(const Key('budget-total')), findsNothing);
  });

  testWidgets('une assurance annuelle donne le total, la mise de côté et le mois', (pTester) async {
    await open(pTester, [insurance()]);

    expect(find.text('Année 2026'), findsOneWidget);
    expect(find.textContaining('600,00'), findsWidgets);
    expect(find.textContaining('50,00'), findsOneWidget);
    expect(find.byKey(const Key('budget-remaining')), findsOneWidget);
    expect(find.byKey(const Key('budget-month-12')), findsOneWidget);
    expect(find.text('Assurance habitation'), findsOneWidget);
  });

  testWidgets('l\'année suivante garde la dépense sans reste à payer du mois', (pTester) async {
    await open(pTester, [insurance()]);

    await pTester.tap(find.byKey(const Key('budget-next')));
    await pTester.pumpAndSettle();

    expect(find.text('Année 2027'), findsOneWidget);
    expect(find.byKey(const Key('budget-month-12')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('budget-previous')));
    await pTester.tap(find.byKey(const Key('budget-previous')));
    await pTester.pumpAndSettle();

    expect(find.text('Année 2025'), findsOneWidget);
    expect(find.byKey(const Key('budget-month-12')), findsOneWidget);
  });
  testWidgets('la taxe foncière d\'un logement loué est prévue en octobre', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setRental(
      RentalData(
        units: const [RentalUnit(id: 'u', name: 'Studio fictif')],
        expenses: [
          RentalExpense(
            id: 't',
            unitId: 'u',
            kind: RentalExpenseKind.propertyTax,
            amountCents: 90000,
            paidOn: DateTime(2025, 10, 20),
          ),
        ],
      ),
    );
    final vItems = ItemsController(MemoryItemStore(const []), clock: () => fixedNow);
    await vItems.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(YearBudgetScreen(items: vItems, settings: vSettings)));
    await pTester.pumpAndSettle();

    expect(find.textContaining('Studio fictif'), findsOneWidget);
    expect(find.byKey(const Key('budget-month-10')), findsOneWidget);
  });
  testWidgets('l\'acompte noté ajoute une ligne chaque mois', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    final vItems = ItemsController(MemoryItemStore(const []), clock: () => fixedNow);
    await vItems.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(YearBudgetScreen(items: vItems, settings: vSettings)));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('budget-month-1')), findsNothing);

    await pTester.tap(find.byKey(const Key('budget-installment')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('installment-amount')), '80');
    await pTester.tap(find.byKey(const Key('installment-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.taxInstallmentCents, 8000);
    expect(find.byKey(const Key('budget-month-1')), findsOneWidget);
    expect(find.byKey(const Key('budget-month-12')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('budget-installment')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('installment-amount')), '');
    await pTester.tap(find.byKey(const Key('installment-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.taxInstallmentCents, 0);
  });
  testWidgets('le taux de prélèvement estime l\'acompte d\'après les loyers de l\'an dernier', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setRental(
      const RentalData(
        units: [RentalUnit(id: 'u', name: 'Studio fictif')],
        rents: [RentalRent(unitId: 'u', year: 2025, cents: 600000)],
      ),
    );
    final vItems = ItemsController(MemoryItemStore(const []), clock: () => fixedNow);
    await vItems.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(YearBudgetScreen(items: vItems, settings: vSettings)));
    await pTester.pumpAndSettle();

    await pTester.tap(find.byKey(const Key('budget-installment')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('installment-use')), findsNothing);

    await pTester.enterText(find.byKey(const Key('installment-rate')), '12');
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('installment-use')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('installment-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.taxRatePercent, 12);
    expect(vSettings.taxInstallmentCents, 4200);
  });
  testWidgets('le taux du conjoint et sa part des loyers changent l\'estimation', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setRental(
      const RentalData(
        units: [RentalUnit(id: 'u', name: 'Studio fictif')],
        rents: [RentalRent(unitId: 'u', year: 2025, cents: 600000)],
      ),
    );
    final vItems = ItemsController(MemoryItemStore(const []), clock: () => fixedNow);
    await vItems.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(YearBudgetScreen(items: vItems, settings: vSettings)));
    await pTester.pumpAndSettle();

    await pTester.tap(find.byKey(const Key('budget-installment')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('installment-rate')), '10');
    await pTester.enterText(find.byKey(const Key('installment-spouse-rate')), '20');
    await pTester.enterText(find.byKey(const Key('installment-spouse-share')), '50');
    await pTester.pumpAndSettle();
    await pTester.ensureVisible(find.byKey(const Key('installment-use')));
    await pTester.tap(find.byKey(const Key('installment-use')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('installment-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.taxRateSpousePercent, 20);
    expect(vSettings.taxSpouseSharePercent, 50);
    expect(vSettings.taxInstallmentCents, 5250);
  });

  testWidgets('la photo de l\'avis remplit le taux, ou dit qu\'elle n\'a rien lu', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    final vItems = ItemsController(MemoryItemStore(const []), clock: () => fixedNow);
    await vItems.load();
    var vText = 'Avis\nTaux de prélèvement à la source : 11,5 %';
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(YearBudgetScreen(items: vItems, settings: vSettings, readPhoto: () async => vText)),
    );
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('budget-installment')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('installment-photo')));
    await pTester.pumpAndSettle();

    expect(
      pTester.widget<TextField>(find.byKey(const Key('installment-rate'))).controller!.text,
      '11,5',
    );
    expect(find.byKey(const Key('installment-photo-message')), findsOneWidget);

    vText = 'Rien d\'utile';
    await pTester.tap(find.byKey(const Key('installment-photo')));
    await pTester.pumpAndSettle();

    expect(find.textContaining('Aucun taux lu'), findsOneWidget);
  });

  testWidgets('la photo de l\'avis garde aussi le revenu fiscal et les parts', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    final vItems = ItemsController(MemoryItemStore(const []), clock: () => fixedNow);
    await vItems.load();
    const vText =
        'Taux de prélèvement : 9 %\nRevenu fiscal de référence : 38 400 €\nNombre de parts : 2,5';
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(YearBudgetScreen(items: vItems, settings: vSettings, readPhoto: () async => vText)),
    );
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('budget-installment')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('installment-photo')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('installment-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.taxIncomeCents, 3840000);
    expect(vSettings.taxParts, 2.5);
    expect(find.textContaining('2,5 parts'), findsOneWidget);
  });
}
