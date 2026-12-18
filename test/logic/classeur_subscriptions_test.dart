import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/classeur_import.dart';
import 'package:jalon/logic/classeur_subscriptions.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/papers.dart';

ClasseurDocument bill(String pIssuer, int pMonth, int? pCents, {PaperKind? pKind}) =>
    ClasseurDocument(
      person: 'Rémi',
      kind: pKind ?? PaperKind.energyBill,
      period: DateTime(2026, pMonth),
      issuer: pIssuer,
      amountCents: pCents,
    );

void main() {
  const vEnergy = JalonItem(
    id: 'e',
    family: DueFamily.subscription,
    name: 'Électricité EDF',
    amountCents: 8000,
    period: BillingPeriod.monthly,
  );
  const vBox = JalonItem(
    id: 'b',
    family: DueFamily.subscription,
    name: 'Box internet',
    contact: 'Free',
    period: BillingPeriod.monthly,
  );

  test('la dernière facture d\'un émetteur met à jour le montant de son abonnement', () {
    final vPlan = planClasseurSubscriptions(
      ClasseurExchange(
        documents: [bill('EDF', 10, 8500), bill('edf', 11, 9100), bill('EDF', 9, 7000)],
      ),
      [vEnergy, vBox],
    );

    expect(vPlan.updates, hasLength(1));
    final vUpdated = vPlan.updates.single.apply();
    expect(vUpdated.amountCents, 9100);
    expect(vUpdated.priceChanges.single.fromCents, 8000);
    expect(vUpdated.priceChanges.single.date, DateTime(2026, 11));
    expect(vPlan.unmatched, isEmpty);
  });

  test('un abonnement sans montant le prend, sans changement de prix', () {
    final vPlan = planClasseurSubscriptions(
      ClasseurExchange(documents: [bill('Free', 11, 2999, pKind: PaperKind.phoneBill)]),
      [vEnergy, vBox],
    );

    final vUpdated = vPlan.updates.single.apply();
    expect(vUpdated.id, 'b');
    expect(vUpdated.amountCents, 2999);
    expect(vUpdated.priceChanges, isEmpty);
  });

  test('un montant déjà juste, un autre papier ou une facture sans montant ne proposent rien', () {
    final vPlan = planClasseurSubscriptions(
      ClasseurExchange(
        documents: [
          bill('EDF', 11, 8000),
          bill('Free', 11, null),
          bill('Banque', 11, 1200, pKind: PaperKind.bankStatement),
          bill('x', 11, 500),
        ],
      ),
      [vEnergy, vBox],
    );

    expect(vPlan.isEmpty, isTrue);
  });

  test('un émetteur sans abonnement en cours est signalé', () {
    final vPlan = planClasseurSubscriptions(
      ClasseurExchange(documents: [bill('Engie', 11, 4000), bill('EDF', 11, 9000)]),
      [vEnergy.copyWith(stopped: true)],
    );

    expect(vPlan.updates, isEmpty);
    expect(vPlan.unmatched, ['EDF', 'Engie']);
  });
}
