import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/trip_plan.dart';
import 'package:jalon/logic/trips.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/proof_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/trip_bills_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<SettingsController> _settings() async {
  final vSettings = SettingsController(MemorySettingsStore());
  await vSettings.load();
  await vSettings.setTrip(
    Trip(
      id: 't',
      destination: 'Rome',
      start: DateTime(2027, 3, 10),
      end: DateTime(2027, 3, 17),
      expenses: const [TripExpense(id: 'e1', label: 'Restaurant', cents: 4200)],
    ),
  );

  return vSettings;
}

Future<void> _open(WidgetTester pTester, SettingsController pSettings, ProofStore? pProofs) async {
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(
    localized(
      TripBillsScreen(settings: pSettings, tripId: 't', now: () => fixedNow, proofs: pProofs),
    ),
  );
}

void main() {
  test('le ticket d\'une dépense passe par le JSON et survit à un changement de dépense', () {
    const vOne = TripExpense(id: 'e', label: 'Taxi', cents: 1500, proof: 'ticket.jpg');

    expect(TripExpense.fromJson(vOne.toJson())!.proof, 'ticket.jpg');
    expect(vOne.copyWith(planned: true).proof, 'ticket.jpg');
    expect(vOne.withProof(null).proof, isNull);
    expect(
      const TripExpense(id: 'e', label: 'Taxi', cents: 1500).toJson().containsKey('proof'),
      isFalse,
    );
    expect(
      TripExpense.fromJson({'id': 'e', 'label': 'Taxi', 'cents': 1500, 'proof': ''})!.proof,
      isNull,
    );
  });

  testWidgets('joindre une photo garde le ticket, le voir puis le retirer efface le fichier', (
    pTester,
  ) async {
    final vSettings = await _settings();
    final vStore = MemoryProofStore(next: 'ticket.jpg');
    await _open(pTester, vSettings, vStore);

    await pTester.tap(find.byKey(const Key('trip-expense-ticket-e1')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('trip-ticket-camera')));
    await pTester.pumpAndSettle();

    expect(vSettings.trips.single.expenses.single.proof, 'ticket.jpg');
    expect(vStore.sources, [ProofSource.camera]);

    await pTester.tap(find.byKey(const Key('trip-expense-ticket-e1')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('trip-ticket-image')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('trip-ticket-remove')));
    await pTester.pumpAndSettle();

    expect(vSettings.trips.single.expenses.single.proof, isNull);
    expect(vStore.removed, ['ticket.jpg']);
  });

  testWidgets('renoncer au choix ne change rien, et supprimer la dépense efface son ticket', (
    pTester,
  ) async {
    final vSettings = await _settings();
    final vStore = MemoryProofStore(next: 'ticket.jpg');
    await _open(pTester, vSettings, vStore);

    await pTester.tap(find.byKey(const Key('trip-expense-ticket-e1')));
    await pTester.pumpAndSettle();
    await pTester.tapAt(const Offset(5, 5));
    await pTester.pumpAndSettle();

    expect(vSettings.trips.single.expenses.single.proof, isNull);

    vStore.next = 'ticket.jpg';
    await pTester.tap(find.byKey(const Key('trip-expense-ticket-e1')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('trip-ticket-gallery')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('trip-expense-delete-e1')));
    await pTester.pumpAndSettle();

    expect(vSettings.trips.single.expenses, isEmpty);
    expect(vStore.removed, ['ticket.jpg']);
  });

  testWidgets('sans pièces jointes, la dépense n\'a pas de bouton ticket', (pTester) async {
    final vSettings = await _settings();
    await _open(pTester, vSettings, null);

    expect(find.byKey(const Key('trip-expense-ticket-e1')), findsNothing);
  });
}
