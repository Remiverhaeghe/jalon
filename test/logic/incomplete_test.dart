import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/incomplete.dart';
import 'package:jalon/logic/item.dart';

void main() {
  test('un abonnement sans montant ni rythme est signalé', () {
    final vFound = incompleteItems(const [
      JalonItem(id: 'a', family: DueFamily.subscription, name: 'Sans rien'),
    ]);

    expect(vFound.single.missing, [MissingField.amount, MissingField.period]);
  });

  test('le préavis n\'est demandé qu\'à un abonnement chiffré', () {
    final vFound = incompleteItems(const [
      JalonItem(
        id: 'a',
        family: DueFamily.subscription,
        name: 'Chiffré',
        amountCents: 1000,
        period: BillingPeriod.monthly,
      ),
      JalonItem(
        id: 'b',
        family: DueFamily.subscription,
        name: 'Complet',
        amountCents: 1000,
        period: BillingPeriod.monthly,
        noticeDays: 30,
      ),
    ]);

    expect(vFound.single.item.id, 'a');
    expect(vFound.single.missing, [MissingField.notice]);
  });

  test('un entretien sans rythme et une garantie sans durée sont signalés', () {
    final vFound = incompleteItems([
      const JalonItem(id: 'u', family: DueFamily.upkeep, name: 'Entretien'),
      const JalonItem(id: 'u2', family: DueFamily.upkeep, name: 'Au km', everyKm: 15000),
      JalonItem(id: 'w', family: DueFamily.warranty, name: 'Garantie', purchased: DateTime(2026)),
    ]);

    expect([for (final vOne in vFound) vOne.item.id], ['u', 'w']);
    expect(vFound.last.missing, [MissingField.warrantyMonths]);
  });

  test('un élément arrêté n\'est pas signalé', () {
    expect(
      incompleteItems(const [
        JalonItem(id: 'a', family: DueFamily.subscription, name: 'Fini', stopped: true),
      ]),
      isEmpty,
    );
  });
}
