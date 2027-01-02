import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/identity_documents.dart';
import 'package:jalon/logic/profiles.dart';
import 'package:jalon/logic/trip_plan.dart';
import 'package:jalon/logic/trips.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/trips_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

void main() {
  testWidgets('ajouter, voir l\'alerte de pièce d\'identité, supprimer', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setProfile(const Profile(id: 'lea', name: 'Léa'));
    final vPapers = PapersController(MemoryPaperStore(), clock: () => fixedNow);
    await vPapers.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(TripsScreen(settings: vSettings, papers: vPapers, now: () => fixedNow)),
    );
    expect(
      find.text(
        'Aucun voyage. Note la destination et les dates : Jalon vérifie les pièces d\'identité de ceux qui partent.',
      ),
      findsOneWidget,
    );

    await pTester.tap(find.byKey(const Key('trip-add')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('trip-save')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('trip-invalid')), findsOneWidget);

    await pTester.enterText(find.byKey(const Key('trip-destination')), 'Lisbonne');
    await pTester.enterText(find.byKey(const Key('trip-start')), '10/03/2027');
    await pTester.enterText(find.byKey(const Key('trip-end')), '17/03/2027');
    await pTester.tap(find.byKey(const Key('trip-who-lea')));
    await pTester.pump();
    await pTester.tap(find.byKey(const Key('trip-save')));
    await pTester.pumpAndSettle();

    final vTrip = vSettings.trips.single;
    expect(vTrip.destination, 'Lisbonne');
    expect(vTrip.travellers.toSet(), {'', 'lea'});
    expect(find.text('Lisbonne'), findsOneWidget);
    expect(find.byKey(Key('trip-alert-${vTrip.id}-')), findsOneWidget);
    expect(find.byKey(Key('trip-alert-${vTrip.id}-lea')), findsOneWidget);

    final vFolder = await vPapers.addFolder('Léa', pOwnerId: 'lea');
    await vPapers.saveIdentity(
      IdentityDocument(
        id: 'd1',
        folderId: vFolder.id,
        kind: IdentityKind.passport,
        expires: DateTime(2031, 1, 1),
      ),
    );
    await pTester.pump();
    expect(find.byKey(Key('trip-alert-${vTrip.id}-lea')), findsNothing);

    await pTester.tap(find.byKey(Key('trip-checklist-${vTrip.id}')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('trip-check-visa')));
    await pTester.pumpAndSettle();
    expect(vSettings.trips.single.done, ['visa']);
    await pTester.tap(find.byKey(const Key('trip-check-visa')));
    await pTester.pumpAndSettle();
    expect(vSettings.trips.single.done, isEmpty);
    await pTester.tap(find.byKey(const Key('trip-check-insurance')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.text('Fermer'));
    await pTester.pumpAndSettle();
    expect(find.text('Avant de partir : 1 sur 9'), findsOneWidget);

    await pTester.tap(find.byKey(Key('trip-delete-${vTrip.id}')));
    await pTester.pump();
    expect(vSettings.trips, isEmpty);
  });

  testWidgets('la liste propose de mettre des abonnements en pause jusqu\'au retour', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setTrip(
      Trip(id: 't', destination: 'Rome', start: DateTime(2027, 3, 10), end: DateTime(2027, 3, 17)),
    );
    final vItems = ItemsController(
      MemoryItemStore([sampleSubscription(), sampleSubscription(pId: 'b', pName: 'Musique')]),
      clock: () => fixedNow,
    );
    await vItems.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(TripsScreen(settings: vSettings, items: vItems, now: () => fixedNow)),
    );

    await pTester.tap(find.byKey(const Key('trip-checklist-t')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('trip-pause')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('trip-pause-b')));
    await pTester.pump();
    await pTester.tap(find.byKey(const Key('trip-pause-ok')));
    await pTester.pumpAndSettle();

    expect(vItems.byId('a')!.pausedUntil, DateTime(2027, 3, 17));
    expect(vItems.byId('b')!.pausedUntil, isNull);
  });

  testWidgets('les factures du voyage : total, à payer et partage entre voyageurs', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setProfile(const Profile(id: 'lea', name: 'Léa'));
    await vSettings.setTrip(
      Trip(
        id: 't',
        destination: 'Voyage en Italie',
        start: DateTime(2027, 3, 10),
        end: DateTime(2027, 3, 17),
        travellers: const ['', 'lea'],
      ),
    );
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(TripsScreen(settings: vSettings, now: () => fixedNow)));

    expect(find.byKey(const Key('trip-light-t')), findsOneWidget);
    await pTester.tap(find.byKey(const Key('trip-bills-t')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('trip-expense-add')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('trip-expense-save')));
    await pTester.pump();
    expect(find.byKey(const Key('trip-expense-invalid')), findsOneWidget);

    await pTester.enterText(find.byKey(const Key('trip-expense-label')), 'Vols');
    await pTester.enterText(find.byKey(const Key('trip-expense-amount')), '200');
    await pTester.tap(find.byKey(const Key('trip-paid-lea')));
    await pTester.tap(find.byKey(const Key('trip-expense-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.trips.single.expenses.single.cents, 20000);
    expect(find.byKey(const Key('trip-share--lea')), findsOneWidget);
    expect(find.textContaining('Moi rembourse Léa'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('trip-expense-add')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('trip-expense-label')), 'Hôtel');
    await pTester.enterText(find.byKey(const Key('trip-expense-amount')), '300');
    await pTester.tap(find.byKey(const Key('trip-expense-planned')));
    await pTester.tap(find.byKey(const Key('trip-expense-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.trips.single.expenses.last.planned, isTrue);
    final vId = vSettings.trips.single.expenses.last.id;
    await pTester.tap(find.byKey(Key('trip-expense-pay-$vId')));
    await pTester.pumpAndSettle();
    expect(vSettings.trips.single.expenses.last.planned, isFalse);
    await pTester.tap(find.byKey(Key('trip-expense-delete-$vId')));
    await pTester.pumpAndSettle();
    expect(vSettings.trips.single.expenses, hasLength(1));

    await pTester.tap(find.byKey(const Key('trip-expense-add')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('trip-expense-label')), 'Musée');
    await pTester.enterText(find.byKey(const Key('trip-expense-amount')), '100');
    await pTester.enterText(find.byKey(const Key('trip-expense-currency')), 'usd');
    await pTester.tap(find.byKey(const Key('trip-expense-save')));
    await pTester.pump();
    expect(find.byKey(const Key('trip-expense-invalid')), findsOneWidget);

    await pTester.enterText(find.byKey(const Key('trip-expense-rate')), '0,9');
    await pTester.tap(find.byKey(const Key('trip-expense-save')));
    await pTester.pumpAndSettle();
    final vForeign = vSettings.trips.single.expenses.last;
    expect(vForeign.currency, 'USD');
    expect(vForeign.cents, 9000);
    expect(find.textContaining('100.00 USD'), findsOneWidget);

    final vMove = tripSettlements(vSettings.trips.single).first;
    await pTester.tap(find.byKey(Key('trip-repaid-${vMove.from}-${vMove.to}')));
    await pTester.pumpAndSettle();
    expect(vSettings.trips.single.repayments, hasLength(1));
    expect(find.byKey(const Key('trip-repayment-0')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('trip-repayment-delete-0')));
    await pTester.pumpAndSettle();
    expect(vSettings.trips.single.repayments, isEmpty);
  });
}
