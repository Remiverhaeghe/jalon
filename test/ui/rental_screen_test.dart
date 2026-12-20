import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/rental_lease.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/file_sharer.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/proof_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/rental_dialogs.dart';
import 'package:jalon/ui/rental_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<SettingsController> open(
  WidgetTester pTester, [
  RentalData pData = const RentalData(),
  ItemsController? pItems,
  FileSharer pSharer = const SystemFileSharer(),
]) async {
  final vSettings = SettingsController(MemorySettingsStore());
  await vSettings.load();
  await vSettings.setRental(pData);
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(
    localized(RentalScreen(settings: vSettings, now: fixedNow, items: pItems, sharer: pSharer)),
  );

  return vSettings;
}

void main() {
  testWidgets('ajouter un logement vide, ses loyers et des travaux donne ce qu\'il faut déclarer', (
    pTester,
  ) async {
    final vSettings = await open(pTester);
    expect(find.text('Aucun logement : ajoute-en un avec le bouton.'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('rental-add-unit')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('rental-unit-name')), 'Studio fictif');
    await pTester.tap(find.byKey(const Key('rental-unit-save')));
    await pTester.pumpAndSettle();
    final vUnit = vSettings.rental.units.single;
    expect(vUnit.kind, RentalKind.unfurnished);

    await pTester.tap(find.byKey(Key('rental-rent-${vUnit.id}')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('rental-rent')), '7200');
    await pTester.tap(find.byKey(const Key('rental-rent-save')));
    await pTester.pumpAndSettle();
    expect(vSettings.rental.rentOf(vUnit.id, 2026), 720000);

    await pTester.tap(find.byKey(Key('rental-add-expense-${vUnit.id}')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('rental-expense-help')), findsOneWidget);
    expect(find.textContaining('Déductible (ligne 224)'), findsOneWidget);
    await pTester.enterText(find.byKey(const Key('rental-expense-amount')), '1250,50');
    await pTester.enterText(find.byKey(const Key('rental-expense-label')), 'Chaudière');
    await pTester.tap(find.byKey(const Key('rental-expense-save')));
    await pTester.pumpAndSettle();

    final vExpense = vSettings.rental.expenses.single;
    expect(vExpense.amountCents, 125050);
    expect(vExpense.kind, RentalExpenseKind.repair);
    expect(vExpense.paidOn, DateTime(2026, 12, 6));
    expect(find.textContaining('Travaux à déclarer : 1 250,50'), findsOneWidget);
    expect(find.byKey(const Key('rental-advice')), findsOneWidget);
    expect(find.byKey(const Key('rental-furnished')), findsNothing);
  });

  testWidgets('une dépense change de nature et l\'aide suit', (pTester) async {
    final vSettings = await open(
      pTester,
      const RentalData(
        units: [RentalUnit(id: 'v', name: 'Studio fictif')],
      ),
    );

    await pTester.tap(find.byKey(const Key('rental-add-expense-v')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('rental-expense-kind')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.text('Agrandissement, construction').last);
    await pTester.pumpAndSettle();
    expect(find.textContaining('jamais déductible'), findsOneWidget);
    await pTester.enterText(find.byKey(const Key('rental-expense-amount')), '9000');
    await pTester.tap(find.byKey(const Key('rental-expense-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.rental.expenses.single.kind, RentalExpenseKind.enlargement);
    expect(find.textContaining('Travaux à déclarer : 0,00'), findsOneWidget);
    expect(find.textContaining('Payé mais pas déductible : 9 000,00'), findsOneWidget);

    await pTester.tap(
      find.byKey(Key('rental-expense-remove-${vSettings.rental.expenses.single.id}')),
    );
    await pTester.pumpAndSettle();
    expect(vSettings.rental.expenses, isEmpty);
  });

  testWidgets('un logement meublé montre ce qui s\'amortit, l\'année se choisit', (pTester) async {
    final vSettings = await open(
      pTester,
      const RentalData(
            units: [RentalUnit(id: 'm', name: 'Meublé fictif', kind: RentalKind.furnished)],
          )
          .withRent('m', 2025, 900000)
          .withExpense(
            RentalExpense(
              id: 'e',
              unitId: 'm',
              kind: RentalExpenseKind.improvement,
              amountCents: 600000,
              paidOn: DateTime(2025, 5, 2),
            ),
          ),
    );

    expect(find.byKey(const Key('rental-foncier')), findsNothing);
    await pTester.tap(find.byKey(const Key('rental-year-2025')));
    await pTester.pumpAndSettle();

    expect(find.textContaining('À amortir sur plusieurs années'), findsOneWidget);
    expect(find.textContaining('6 000,00'), findsWidgets);
    expect(find.textContaining('Micro-BIC : 4 500,00'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('rental-expense-e')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('rental-expense-amount')), '6500');
    await pTester.tap(find.byKey(const Key('rental-expense-save')));
    await pTester.pumpAndSettle();
    expect(vSettings.rental.expenses.single.amountCents, 650000);
  });

  testWidgets('retirer un logement demande confirmation', (pTester) async {
    final vSettings = await open(
      pTester,
      const RentalData(
        units: [RentalUnit(id: 'v', name: 'Studio fictif')],
      ),
    );

    await pTester.tap(find.byKey(const Key('rental-remove-v')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.text('Annuler'));
    await pTester.pumpAndSettle();
    expect(vSettings.rental.units, hasLength(1));

    await pTester.tap(find.byKey(const Key('rental-remove-v')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('rental-remove-ok')));
    await pTester.pumpAndSettle();
    expect(vSettings.rental.units, isEmpty);
  });

  test('un montant se réécrit sans décimales inutiles', () {
    expect(plainEuros(3840), '38,40');
    expect(plainEuros(12000), '120');
  });

  RentalData both() =>
      const RentalData(
            units: [
              RentalUnit(id: 'v', name: 'Studio fictif'),
              RentalUnit(id: 'm', name: 'Meublé fictif', kind: RentalKind.furnished),
            ],
          )
          .withRent('v', 2026, 720000)
          .withRent('m', 2026, 900000)
          .withExpense(
            RentalExpense(
              id: 'e',
              unitId: 'v',
              kind: RentalExpenseKind.repair,
              amountCents: 120000,
              paidOn: DateTime(2026, 3, 2),
              label: 'Chaudière fictive',
            ),
          );

  testWidgets('la fiche de l\'année se partage en PDF', (pTester) async {
    final vSharer = MemoryFileSharer();
    await open(pTester, both(), null, vSharer);

    expect(find.byKey(const Key('rental-reminder')), findsNothing);
    await pTester.tap(find.byKey(const Key('rental-pdf')));
    await pTester.pumpAndSettle();

    expect(vSharer.sharedBytes.single.name, 'logements-2026.pdf');
    expect(vSharer.sharedBytes.single.mime, 'application/pdf');
  });

  testWidgets('l\'export pour le comptable part en CSV', (pTester) async {
    final vSharer = MemoryFileSharer();
    await open(pTester, both(), null, vSharer);

    await pTester.tap(find.byKey(const Key('rental-accounting')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('accounting-csv')));
    await pTester.pumpAndSettle();

    final vShared = vSharer.shared.single;
    expect(vShared.name, 'comptable-2026.csv');
    expect(vShared.content, contains('Chaudière fictive;-1200,00'));
  });

  testWidgets('le dossier du comptable demande un mot de passe de 8 caractères', (pTester) async {
    final vSharer = MemoryFileSharer();
    await open(pTester, both(), null, vSharer);

    await pTester.tap(find.byKey(const Key('rental-accounting')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('accounting-pdf')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('accounting-password')), 'court');
    await pTester.tap(find.byKey(const Key('accounting-password-ok')));
    await pTester.pumpAndSettle();
    expect(vSharer.sharedBytes, isEmpty);

    await pTester.enterText(find.byKey(const Key('accounting-password')), 'motdepasse');
    await pTester.tap(find.byKey(const Key('accounting-password-ok')));
    await pTester.pumpAndSettle();

    expect(vSharer.sharedBytes.single.name, 'comptable-2026.pdf');
  });

  testWidgets('le rappel de déclaration se pose une fois, à la date de la zone', (pTester) async {
    final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
    await vItems.load();
    await open(pTester, both(), vItems);

    await pTester.tap(find.byKey(const Key('rental-reminder')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('rental-zone-third')));
    await pTester.pumpAndSettle();

    final vItem = vItems.items.single;
    expect(vItem.name, 'Déclarer les loyers (2044)');
    expect(vItem.everyMonths, 12);
    expect(find.text('Rappel posé pour le 3 juin 2027'), findsOneWidget);
    expect(find.byKey(const Key('rental-reminder')), findsNothing);
  });

  testWidgets('renoncer au choix de la zone ne pose pas de rappel', (pTester) async {
    final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
    await vItems.load();
    await open(pTester, both(), vItems);

    await pTester.tap(find.byKey(const Key('rental-reminder')));
    await pTester.pumpAndSettle();
    await pTester.tapAt(const Offset(5, 5));
    await pTester.pumpAndSettle();

    expect(vItems.items, isEmpty);
  });

  testWidgets('une facture photographiée remplit la dépense du logement', (pTester) async {
    final vProofs = MemoryProofStore()
      ..text = 'Plomberie Exemple\nDate : 14/11/2026\nTotal TTC                149,90 €\n';
    final vItems = ItemsController(MemoryItemStore(), proofs: vProofs, clock: () => fixedNow);
    await vItems.load();
    final vSettings = await open(pTester, both(), vItems);

    await pTester.tap(find.byKey(const Key('rental-add-expense-v')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('rental-invoice')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('rental-invoice-gallery')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('rental-expense-save')));
    await pTester.pumpAndSettle();

    final vExpense = vSettings.rental.expenses.firstWhere((pExpense) => pExpense.id != 'e');
    expect(vExpense.amountCents, 14990);
    expect(vExpense.paidOn, DateTime(2026, 11, 14));
    expect(vExpense.label, 'Plomberie Exemple');
  });

  testWidgets('une photo illisible ne change rien à la dépense', (pTester) async {
    final vProofs = MemoryProofStore();
    final vItems = ItemsController(MemoryItemStore(), proofs: vProofs, clock: () => fixedNow);
    await vItems.load();
    await open(pTester, both(), vItems);

    await pTester.tap(find.byKey(const Key('rental-add-expense-v')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('rental-invoice')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('rental-invoice-camera')));
    await pTester.pumpAndSettle();

    expect(vProofs.sources, [ProofSource.camera]);
    expect(find.textContaining('Rien de lisible'), findsOneWidget);
  });

  testWidgets('la taxe foncière d\'un logement montre la hausse et la part des loyers', (
    pTester,
  ) async {
    const vUnit = RentalUnit(id: 'u1', name: 'Studio fictif');
    await open(
      pTester,
      RentalData(
        units: const [vUnit],
        rents: const [RentalRent(unitId: 'u1', year: 2026, cents: 1000000)],
        expenses: [
          RentalExpense(
            id: 'e1',
            unitId: 'u1',
            kind: RentalExpenseKind.propertyTax,
            amountCents: 100000,
            paidOn: DateTime(2025, 10, 15),
          ),
          RentalExpense(
            id: 'e2',
            unitId: 'u1',
            kind: RentalExpenseKind.propertyTax,
            amountCents: 110000,
            paidOn: DateTime(2026, 10, 15),
          ),
        ],
      ),
    );
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('rental-property-tax-u1')), findsOneWidget);
    expect(find.textContaining('Taxe foncière 2026 :'), findsOneWidget);
    expect(find.textContaining('100,00'), findsWidgets);
    expect(find.textContaining('+10,0 % sur 2025'), findsOneWidget);
    expect(find.textContaining('11,0 % des loyers'), findsOneWidget);
  });

  testWidgets('une taxe foncière de l\'an dernier non saisie est signalée', (pTester) async {
    const vUnit = RentalUnit(id: 'u1', name: 'Studio fictif');
    await open(
      pTester,
      RentalData(
        units: const [vUnit],
        expenses: [
          RentalExpense(
            id: 'e1',
            unitId: 'u1',
            kind: RentalExpenseKind.propertyTax,
            amountCents: 100000,
            paidOn: DateTime(2025, 10, 15),
          ),
        ],
      ),
    );
    await pTester.pumpAndSettle();

    expect(find.textContaining('Taxe foncière 2026 pas encore saisie'), findsOneWidget);
  });

  testWidgets('un logement dont le bail est fini montre depuis quand il est vacant', (
    pTester,
  ) async {
    const vUnit = RentalUnit(id: 'u1', name: 'Studio fictif');
    await open(
      pTester,
      RentalData(
        units: const [vUnit],
        leases: [
          RentalLease(
            unitId: 'u1',
            tenant: 'Locataire fictif',
            start: DateTime(2024, 1, 1),
            end: DateTime(2026, 11, 5),
            rentCents: 60000,
          ),
        ],
      ),
    );
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('rental-vacant-u1')), findsOneWidget);
    expect(find.textContaining('Sans locataire depuis le'), findsOneWidget);
    expect(find.textContaining('30 jours'), findsOneWidget);
  });

  testWidgets('un déficit foncier reportable se lit avec sa dernière année d\'imputation', (
    pTester,
  ) async {
    await open(
      pTester,
      RentalData(
        units: const [RentalUnit(id: 'v', name: 'Studio fictif')],
        expenses: [
          RentalExpense(
            id: 'i',
            unitId: 'v',
            kind: RentalExpenseKind.loanInterest,
            amountCents: 500000,
            paidOn: DateTime(2025, 6, 1),
          ),
        ],
      ),
    );

    expect(find.byKey(const Key('rental-deficit-card')), findsOneWidget);
    expect(find.textContaining('jusqu\'en 2035'), findsOneWidget);
  });
}
