import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/agenda.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/rental_lease.dart';

void main() {
  final vLease = RentalLease(
    unitId: 'v',
    tenant: 'Locataire fictif',
    address: '1 rue Exemple',
    start: DateTime(2024, 9, 1),
    rentCents: 65000,
    chargesCents: 5000,
    depositCents: 65000,
    irl: 142.06,
    tenantInsuranceUntil: DateTime(2026, 8, 31),
  );

  test('le bail et le bailleur se relisent sans perte', () {
    final vData = const RentalData(
      landlord: Landlord(name: 'Bailleur fictif', address: '2 rue Exemple'),
    ).withLease(vLease);

    final vBack = RentalData.fromJson(vData.toJson());

    expect(vBack.landlord.name, 'Bailleur fictif');
    expect(vBack.leases.single.toJson(), vLease.toJson());
    expect(vLease.totalCents, 70000);
    expect(RentalLease.fromJson('abîmé'), isNull);
    expect(RentalLease.fromJson({'unit': 'v'}), isNull);
    expect(Landlord.fromJson(null).isEmpty, isTrue);
    expect(const RentalData().toJson().containsKey('leases'), isFalse);
  });

  test('le loyer révisé suit le rapport des IRL', () {
    expect(revisedRent(65000, 142.06, 145.17), 66423);
    expect(revisedRent(65000, null, 145.17), 65000);
  });

  test('la révision tombe à la date anniversaire suivante', () {
    expect(nextAnniversary(vLease, DateTime(2026, 12, 16)), DateTime(2027, 9, 1));
    expect(nextAnniversary(vLease, DateTime(2026, 9, 1)), DateTime(2026, 9, 1));
  });

  test('les mois couverts comptent un mois commencé', () {
    expect(leaseMonths(vLease, 2024), 4);
    expect(leaseMonths(vLease, 2025), 12);
    expect(leaseMonths(vLease.copyWith(end: DateTime(2025, 3, 15)), 2025), 3);
    expect(leaseMonths(vLease, 2023), 0);
  });

  test('la régularisation compare provisions et charges récupérables', () {
    final vData = const RentalData()
        .withExpense(
          RentalExpense(
            id: 'e',
            unitId: 'v',
            kind: RentalExpenseKind.recoverable,
            amountCents: 70000,
            paidOn: DateTime(2025, 6, 1),
          ),
        )
        .withExpense(
          RentalExpense(
            id: 'r',
            unitId: 'v',
            kind: RentalExpenseKind.repair,
            amountCents: 10000,
            paidOn: DateTime(2025, 6, 1),
          ),
        );

    final vRegul = chargesRegularization(vData, vLease, 2025);

    expect(vRegul.provisions, 60000);
    expect(vRegul.actual, 70000);
    expect(vRegul.balance, 10000);
  });

  test('le dépôt se rend sous un ou deux mois après la fin du bail', () {
    final vEnded = vLease.copyWith(end: DateTime(2026, 6, 30));

    expect(depositDeadline(vLease, pConforming: true), isNull);
    expect(depositDeadline(vEnded, pConforming: true), DateTime(2026, 7, 30));
    expect(depositDeadline(vEnded, pConforming: false), DateTime(2026, 8, 30));
    expect(vEnded.copyWith(clearEnd: true).end, isNull);
  });

  test('l\'assurance du locataire est à redemander une fois expirée', () {
    expect(insuranceDue(vLease, DateTime(2026, 8, 31)), isFalse);
    expect(insuranceDue(vLease, DateTime(2026, 9, 1)), isTrue);
  });

  test('le bail en cours est le dernier commencé et pas encore fini', () {
    final vOld = RentalLease(
      unitId: 'v',
      tenant: 'Ancien',
      start: DateTime(2020),
      end: DateTime(2024, 8, 31),
      rentCents: 60000,
    );

    expect(currentLease([vOld, vLease], 'v', DateTime(2026, 12, 16))!.tenant, 'Locataire fictif');
    expect(currentLease([vOld], 'v', DateTime(2026, 12, 16)), isNull);
    expect(currentLease([vLease], 'autre', DateTime(2026, 12, 16)), isNull);
  });

  test('retirer le logement retire ses baux, retirer un bail le retire seul', () {
    final vData = const RentalData(
      units: [RentalUnit(id: 'v', name: 'Studio')],
    ).withLease(vLease);

    expect(vData.withoutLease(vLease).leases, isEmpty);
    expect(vData.withoutUnit('v').leases, isEmpty);
  });

  test('le rappel de révision tombe sur la prochaine date anniversaire du bail', () {
    final vReminder = leaseRevisionReminder(
      pId: 'r',
      pName: 'Révision du loyer',
      pNote: 'Indice à lire sur le site de l\'Insee.',
      pLease: vLease,
      pNow: DateTime(2026, 12, 16),
    );

    expect(nextMaintenance(vReminder), DateTime(2027, 9, 1));
    expect(vReminder.everyMonths, 12);
    expect(vReminder.remindDays, [30, 7]);
  });
}
