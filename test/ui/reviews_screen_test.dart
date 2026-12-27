import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/home_surface_store.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/file_sharer.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/car_log_screen.dart';
import 'package:jalon/ui/costs_screen.dart';
import 'package:jalon/ui/home_cost_screen.dart';
import 'package:jalon/ui/incomplete_screen.dart';
import 'package:jalon/ui/inventory_screen.dart';
import 'package:jalon/ui/renegotiate_screen.dart';
import 'package:jalon/ui/reviews_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<ItemsController> load(List<JalonItem> pItems) async {
  final vItems = ItemsController(MemoryItemStore(pItems), clock: () => fixedNow);
  await vItems.load();

  return vItems;
}

JalonItem car() => JalonItem(
  id: 'v',
  family: DueFamily.upkeep,
  name: 'Vidange test',
  group: 'Voiture test',
  everyMonths: 12,
  history: [
    DoneEntry(date: DateTime(2025, 3, 1), costCents: 12000, km: 80000),
    DoneEntry(date: DateTime(2026, 3, 1), costCents: 13000, km: 95000),
  ],
);

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  testWidgets('le carnet d\'un groupe donne le coût, la distance et part en PDF', (pTester) async {
    final vItems = await load([car()]);
    final vSharer = MemoryFileSharer();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(CarLogScreen(items: vItems, sharer: vSharer)));

    expect(find.byKey(const Key('car-total')), findsOneWidget);
    expect(find.textContaining('250,00'), findsOneWidget);
    expect(find.textContaining('15000 km parcourus'), findsOneWidget);

    await pTester.runAsync(() async {
      await pTester.tap(find.byKey(const Key('car-export')));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    expect(vSharer.sharedBytes.single.name, 'carnet-entretien.pdf');
  });

  testWidgets('sans entretien rangé dans un groupe, le carnet explique quoi faire', (
    pTester,
  ) async {
    final vItems = await load([sampleUpkeep()]);
    await pTester.pumpWidget(localized(CarLogScreen(items: vItems)));

    expect(find.textContaining('Aucun entretien rangé dans un groupe'), findsOneWidget);
  });

  testWidgets('la maison : travaux à prévoir et équipements anciens', (pTester) async {
    final vItems = await load([
      JalonItem(
        id: 'f',
        family: DueFamily.warranty,
        name: 'Four test',
        group: 'Maison test',
        purchased: DateTime(2012, 5, 1),
        warrantyMonths: 24,
      ),
    ]);
    final vSettings = SettingsController(MemorySettingsStore());
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(HomeCostScreen(items: vItems, settings: vSettings)));

    expect(find.byKey(const Key('equipment-Four test')), findsOneWidget);
    expect(find.textContaining('14 ans'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('work-add')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('work-name')), 'Toiture test');
    await pTester.enterText(find.byKey(const Key('work-year')), '2028');
    await pTester.enterText(find.byKey(const Key('work-estimate')), '8000');
    await pTester.tap(find.byKey(const Key('work-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.homeWorks.single.estimateCents, 800000);
    expect(find.textContaining('Toiture test'), findsOneWidget);
    expect(find.textContaining('2028 :'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('home-surface')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('home-surface-field')), '100');
    await pTester.tap(find.byKey(const Key('home-surface-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.homeSurfaceM2, 100);
    expect(find.byKey(const Key('home-m2-2028')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('equipment-years-15')));
    await pTester.pumpAndSettle();
    expect(vSettings.equipmentYears, 15);
    expect(find.byKey(const Key('equipment-none')), findsOneWidget);
  });

  testWidgets('les contrats à regarder disent pourquoi', (pTester) async {
    final vItems = await load([
      sampleSubscription(),
      const JalonItem(
        id: 'b',
        family: DueFamily.subscription,
        name: 'Contrat cher test',
        amountCents: 40000,
        period: BillingPeriod.yearly,
      ),
    ]);
    await pTester.pumpWidget(localized(RenegotiateScreen(items: vItems)));

    expect(find.byKey(const Key('renegotiate-b')), findsOneWidget);
    expect(find.byKey(const Key('renegotiate-a')), findsOneWidget);
    expect(find.text('Coût annuel élevé'), findsOneWidget);
    expect(find.text('Renouvellement dans les 4 prochains mois'), findsOneWidget);
  });

  testWidgets('les bilans ouvrent le carnet', (pTester) async {
    final vItems = await load([car()]);
    await pTester.pumpWidget(localized(ReviewsScreen(items: vItems)));

    await pTester.tap(find.byKey(const Key('review-car')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('car-total')), findsOneWidget);
  });

  testWidgets('le bilan des coûts s\'ouvre depuis les bilans', (pTester) async {
    final vItems = await load([sampleSubscription()]);
    await pTester.pumpWidget(localized(ReviewsScreen(items: vItems)));

    await pTester.tap(find.byKey(const Key('review-costs')));
    await pTester.pumpAndSettle();

    expect(find.byType(CostsScreen), findsOneWidget);
  });

  testWidgets('l\'écran « À compléter » liste ce qui manque à un élément', (pTester) async {
    final vItems = await load([
      const JalonItem(id: 'x', family: DueFamily.subscription, name: 'Contrat vide'),
    ]);
    await pTester.pumpWidget(localized(ReviewsScreen(items: vItems)));

    // Les tuiles chiffrées passent en tête : l'entrée est plus bas dans la liste
    await pTester.scrollUntilVisible(
      find.byKey(const Key('review-incomplete')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('review-incomplete')));
    await pTester.pumpAndSettle();

    expect(find.byType(IncompleteScreen), findsOneWidget);
    expect(find.text('Manque : le montant, le rythme de paiement'), findsOneWidget);
  });

  testWidgets('les appareils s\'ouvrent depuis les bilans', (pTester) async {
    final vItems = await load([]);
    await pTester.pumpWidget(localized(ReviewsScreen(items: vItems)));

    await pTester.ensureVisible(find.byKey(const Key('review-inventory')));
    await pTester.pump();
    await pTester.tap(find.byKey(const Key('review-inventory')));
    await pTester.pumpAndSettle();

    expect(find.byType(InventoryScreen), findsOneWidget);
  });

  testWidgets('le résumé pour un aidant part en PDF', (pTester) async {
    final vItems = await load([sampleSubscription()]);
    final vSharer = MemoryFileSharer();
    await pTester.pumpWidget(localized(ReviewsScreen(items: vItems, sharer: vSharer)));
    await pTester.scrollUntilVisible(find.byKey(const Key('review-summary')), 200);
    await pTester.ensureVisible(find.byKey(const Key('review-summary')));
    await pTester.pump();

    await pTester.runAsync(() async {
      await pTester.tap(find.byKey(const Key('review-summary')));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });

    expect(vSharer.sharedBytes.single.name, 'echeances-30-jours.pdf');
    expect(vSharer.sharedBytes.single.mime, 'application/pdf');
  });
  testWidgets('les tuiles de budget montrent la mise de côté et le reste à payer', (pTester) async {
    final vItems = await load([
      JalonItem(
        id: 'ins',
        family: DueFamily.subscription,
        name: 'Assurance habitation',
        amountCents: 120000,
        period: BillingPeriod.yearly,
        renewal: DateTime(2026, 12, 20),
      ),
    ]);
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await pTester.pumpWidget(localized(ReviewsScreen(items: vItems, settings: vSettings)));

    expect(find.byKey(const Key('tile-provision')), findsOneWidget);
    expect(find.byKey(const Key('tile-remaining')), findsOneWidget);
    expect(pTester.widget<Text>(find.byKey(const Key('tile-provision'))).data, contains('100,00'));
    expect(
      pTester.widget<Text>(find.byKey(const Key('tile-remaining'))).data,
      matches(RegExp(r'.*1[\s\u202f\u00a0]?200,00.*')),
    );
  });

  testWidgets('sans grosse dépense ni réglages, pas de tuile de budget', (pTester) async {
    final vItems = await load([sampleSubscription()]);
    await pTester.pumpWidget(localized(ReviewsScreen(items: vItems)));

    expect(find.byKey(const Key('tile-provision')), findsNothing);
  });
}
