import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/rental_lease.dart';
import 'package:jalon/logic/rental_payments.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/file_sharer.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/rental_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<SettingsController> open(
  WidgetTester pTester,
  RentalData pData, {
  FileSharer pSharer = const SystemFileSharer(),
}) async {
  final vSettings = SettingsController(MemorySettingsStore());
  await vSettings.load();
  await vSettings.setRental(pData);
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(
    localized(RentalScreen(settings: vSettings, now: fixedNow, sharer: pSharer)),
  );

  return vSettings;
}

RentPayment paid(int pMonth) => RentPayment(
  unitId: 'v',
  month: DateTime(2026, pMonth),
  receivedOn: DateTime(2026, pMonth, 4),
  rentCents: 65000,
  chargesCents: 5000,
);

void main() {
  const vStudio = RentalData(
    units: [RentalUnit(id: 'v', name: 'Studio fictif')],
  );
  final vLease = RentalLease(
    unitId: 'v',
    tenant: 'Locataire fictif',
    start: DateTime(2024, 9, 1),
    rentCents: 65000,
    chargesCents: 5000,
    depositCents: 65000,
    irl: 142.06,
  );

  testWidgets('le bail se saisit depuis la fiche du logement', (pTester) async {
    final vSettings = await open(pTester, vStudio);

    await pTester.tap(find.byKey(const Key('lease-add-v')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('lease-tenant')), 'Locataire fictif');
    await pTester.enterText(find.byKey(const Key('lease-rent')), '650');
    await pTester.enterText(find.byKey(const Key('lease-charges')), '50');
    await pTester.enterText(find.byKey(const Key('lease-irl')), '142,06');
    await pTester.tap(find.byKey(const Key('lease-save')));
    await pTester.pumpAndSettle();

    final vSaved = vSettings.rental.leases.single;
    expect(vSaved.rentCents, 65000);
    expect(vSaved.chargesCents, 5000);
    expect(vSaved.irl, 142.06);
    expect(find.text('Locataire fictif'), findsOneWidget);
    expect(find.byKey(const Key('lease-insurance-v')), findsOneWidget);
  });

  testWidgets('la quittance demande le bailleur une fois puis part en PDF', (pTester) async {
    final vSharer = MemoryFileSharer();
    final vSettings = await open(
      pTester,
      vStudio.withLease(vLease).withPayment(paid(12)),
      pSharer: vSharer,
    );

    await pTester.tap(find.byKey(const Key('lease-receipt-v')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('landlord-name')), 'Bailleur fictif');
    await pTester.tap(find.byKey(const Key('landlord-save')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('receipt-month-0')));
    await pTester.pumpAndSettle();

    expect(vSettings.rental.landlord.name, 'Bailleur fictif');
    expect(vSharer.sharedBytes.single.name, 'quittance-2026-12.pdf');
  });

  testWidgets('un mois impayé n\'a pas de quittance', (pTester) async {
    final vSharer = MemoryFileSharer();
    await open(
      pTester,
      vStudio.withLease(vLease).copyWith(landlord: const Landlord(name: 'Bailleur fictif')),
      pSharer: vSharer,
    );

    await pTester.tap(find.byKey(const Key('lease-receipt-v')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('receipt-month-0')));
    await pTester.pumpAndSettle();

    expect(vSharer.sharedBytes, isEmpty);
    expect(find.textContaining('pas noté payé'), findsOneWidget);
  });

  testWidgets('les quittances de l\'année partent en un PDF', (pTester) async {
    final vSharer = MemoryFileSharer();
    await open(
      pTester,
      vStudio
          .withLease(vLease)
          .copyWith(landlord: const Landlord(name: 'Bailleur fictif'))
          .withPayment(paid(10))
          .withPayment(paid(11)),
      pSharer: vSharer,
    );

    await pTester.tap(find.byKey(const Key('lease-receipts-year-v')));
    await pTester.pumpAndSettle();

    expect(vSharer.sharedBytes.single.name, 'quittances-2026.pdf');
  });

  testWidgets('un mois noté payé propose sa quittance', (pTester) async {
    final vSharer = MemoryFileSharer();
    await open(
      pTester,
      vStudio.withLease(vLease).copyWith(landlord: const Landlord(name: 'Bailleur fictif')),
      pSharer: vSharer,
    );

    await pTester.tap(find.byKey(const Key('rent-v-2026-11')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('receipt-after-pay')));
    await pTester.pumpAndSettle();

    expect(vSharer.sharedBytes.single.name, 'quittance-2026-11.pdf');
  });

  testWidgets('la révision à l\'IRL change le loyer', (pTester) async {
    final vSettings = await open(pTester, vStudio.withLease(vLease));

    expect(find.byKey(const Key('lease-revision-v')), findsOneWidget);
    await pTester.tap(find.byKey(const Key('lease-revise-v')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('lease-irl-new')), '145,17');
    await pTester.pump();
    expect(find.byKey(const Key('lease-irl-result')), findsOneWidget);
    await pTester.tap(find.byKey(const Key('lease-irl-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.rental.leases.single.rentCents, 66423);
    expect(vSettings.rental.leases.single.irl, 145.17);
  });

  testWidgets('la lettre de révision demande l\'indice puis part en PDF', (pTester) async {
    final vSharer = MemoryFileSharer();
    final vSettings = await open(pTester, vStudio.withLease(vLease), pSharer: vSharer);

    await pTester.tap(find.byKey(const Key('lease-revision-letter-v')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('lease-irl-new')), '145,17');
    await pTester.pump();
    await pTester.tap(find.byKey(const Key('lease-irl-save')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('landlord-name')), 'Bailleur fictif');
    await pTester.tap(find.byKey(const Key('landlord-save')));
    await pTester.pumpAndSettle();

    expect(vSharer.sharedBytes.single.name, 'revision-loyer.pdf');
    expect(vSettings.rental.leases.single.rentCents, 65000);
  });

  testWidgets('la lettre de régularisation des charges part en PDF', (pTester) async {
    final vSharer = MemoryFileSharer();
    final vData = vStudio
        .withLease(vLease.copyWith(end: DateTime(2026, 6, 30)))
        .withExpense(
          RentalExpense(
            id: 'e',
            unitId: 'v',
            kind: RentalExpenseKind.recoverable,
            amountCents: 20000,
            paidOn: DateTime(2026, 3, 1),
          ),
        );
    await open(pTester, vData, pSharer: vSharer);

    await pTester.tap(find.byKey(const Key('lease-regul-letter-v')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('landlord-name')), 'Bailleur fictif');
    await pTester.tap(find.byKey(const Key('landlord-save')));
    await pTester.pumpAndSettle();

    expect(vSharer.sharedBytes.single.name, 'regularisation-charges-2026.pdf');
  });

  testWidgets('régularisation et dépôt se lisent ; un bail fini propose un nouveau locataire', (
    pTester,
  ) async {
    final vData = vStudio
        .withLease(vLease.copyWith(end: DateTime(2026, 6, 30)))
        .withExpense(
          RentalExpense(
            id: 'e',
            unitId: 'v',
            kind: RentalExpenseKind.recoverable,
            amountCents: 20000,
            paidOn: DateTime(2026, 3, 1),
          ),
        );
    await open(pTester, vData);

    expect(find.byKey(const Key('lease-regul-v')), findsOneWidget);
    expect(find.textContaining('à rendre au locataire'), findsOneWidget);
    expect(find.byKey(const Key('lease-deposit-v')), findsOneWidget);
    expect(find.byKey(const Key('lease-receipt-v')), findsNothing);
    expect(find.byKey(const Key('lease-new-v')), findsOneWidget);
  });

  testWidgets(
    'un congé reçu fixe la fin du bail : 3 mois en vide, 1 mois si le préavis est réduit',
    (pTester) async {
      final vSettings = await open(pTester, vStudio.withLease(vLease));

      await pTester.tap(find.byKey(const Key('lease-notice-v')));
      await pTester.pumpAndSettle();
      await pTester.tap(find.byKey(const Key('notice-save')));
      await pTester.pumpAndSettle();

      expect(vSettings.rental.leases.single.end, DateTime(2027, 3, 6));
      expect(find.byKey(const Key('lease-penalty-v')), findsOneWidget);
      expect(find.byKey(const Key('lease-notice-v')), findsNothing);

      await vSettings.setRental(vStudio.withLease(vLease));
      await pTester.pumpAndSettle();
      await pTester.tap(find.byKey(const Key('lease-notice-v')));
      await pTester.pumpAndSettle();
      await pTester.tap(find.byKey(const Key('notice-reduced')));
      await pTester.pump();
      await pTester.tap(find.byKey(const Key('notice-save')));
      await pTester.pumpAndSettle();

      expect(vSettings.rental.leases.single.end, DateTime(2027, 1, 6));
    },
  );

  testWidgets('le calendrier du bailleur liste révision, assurance et retard', (pTester) async {
    await open(
      pTester,
      vStudio.withLease(
        RentalLease(
          unitId: 'v',
          tenant: 'Locataire fictif',
          start: DateTime(2025, 9, 1),
          rentCents: 65000,
          irl: 142.06,
          tenantInsuranceUntil: DateTime(2026, 11, 30),
        ),
      ),
    );

    expect(find.byKey(const Key('landlord-calendar')), findsOneWidget);
    final vCalendar = find.byKey(const Key('landlord-calendar'));
    expect(
      find.descendant(
        of: vCalendar,
        matching: find.text('Attestation d\'assurance du locataire à redemander'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: vCalendar, matching: find.text('Révision du loyer')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: vCalendar, matching: find.textContaining('en retard')),
      findsWidgets,
    );
  });

  testWidgets('le rendement et la vacance s\'affichent sur la fiche', (pTester) async {
    await open(
      pTester,
      const RentalData(
            units: [RentalUnit(id: 'v', name: 'Studio fictif', priceCents: 12000000)],
          )
          .withRent('v', 2026, 780000)
          .withLease(
            RentalLease(
              unitId: 'v',
              tenant: 'Locataire fictif',
              start: DateTime(2026, 3, 1),
              rentCents: 65000,
            ),
          ),
    );

    expect(
      find.text('Rendement 2026 : brut 6,5 %, net 6,5 % · 2 mois sans locataire'),
      findsOneWidget,
    );
  });

  testWidgets('un loyer se coche reçu ; un retard propose relance et mise en demeure', (
    pTester,
  ) async {
    final vSharer = MemoryFileSharer();
    final vSettings = await open(
      pTester,
      vStudio
          .withLease(vLease.copyWith())
          .copyWith(
            landlord: const Landlord(name: 'Bailleur fictif', address: '2 rue Exemple'),
          ),
      pSharer: vSharer,
    );

    expect(find.byKey(const Key('lease-late-v')), findsOneWidget);
    await pTester.tap(find.byKey(const Key('rent-v-2026-11')));
    await pTester.pumpAndSettle();
    expect(vSettings.rental.payments.single.month, DateTime(2026, 11));
    expect(vSettings.rental.rentOf('v', 2026), 65000);

    await pTester.tap(find.byKey(const Key('lease-reminder-v')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('lease-formal-v')));
    await pTester.pumpAndSettle();

    expect(vSharer.sharedBytes.map((pFile) => pFile.name), [
      'relance-loyer.pdf',
      'mise-en-demeure.pdf',
    ]);
  });
}
