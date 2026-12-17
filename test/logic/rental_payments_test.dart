import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/rental_lease.dart';
import 'package:jalon/logic/rental_payments.dart';

void main() {
  final vLease = RentalLease(
    unitId: 'v',
    tenant: 'Locataire fictif',
    start: DateTime(2026, 9, 15),
    rentCents: 65000,
    chargesCents: 5000,
  );
  RentPayment paid(int pMonth) => RentPayment(
    unitId: 'v',
    month: DateTime(2026, pMonth),
    receivedOn: DateTime(2026, pMonth, 3),
    rentCents: 65000,
    chargesCents: 5000,
  );

  test('un mois est payé, en retard après le 10, à venir, ou hors du bail', () {
    final vNow = DateTime(2026, 12, 6);
    final vPayments = [paid(9), paid(10)];

    expect(rentStatus(vLease, vPayments, DateTime(2026, 8), vNow), RentStatus.outside);
    expect(rentStatus(vLease, vPayments, DateTime(2026, 9), vNow), RentStatus.paid);
    expect(rentStatus(vLease, vPayments, DateTime(2026, 11), vNow), RentStatus.late);
    expect(rentStatus(vLease, vPayments, DateTime(2026, 12), vNow), RentStatus.due);
    expect(
      rentStatus(vLease, vPayments, DateTime(2026, 12), DateTime(2026, 12, 11)),
      RentStatus.late,
    );
    expect(
      rentStatus(vLease.copyWith(end: DateTime(2026, 10, 31)), vPayments, DateTime(2026, 11), vNow),
      RentStatus.outside,
    );
  });

  test('les mois en retard se listent du plus ancien au plus récent', () {
    expect(lateMonths(vLease, [paid(10)], DateTime(2026, 12, 11)), [
      DateTime(2026, 9),
      DateTime(2026, 11),
      DateTime(2026, 12),
    ]);
  });

  test('les loyers reçus font le total de l\'année, hors charges', () {
    expect(rentsReceived([paid(9), paid(10)], 'v', 2026), 130000);
    expect(rentsReceived([paid(9)], 'v', 2025), isNull);
  });

  test('noter un paiement met à jour les loyers de l\'année ; l\'effacer aussi', () {
    final vData = const RentalData(
      units: [RentalUnit(id: 'v', name: 'Studio')],
    ).withPayment(paid(9)).withPayment(paid(10));

    expect(vData.rentOf('v', 2026), 130000);
    expect(RentalData.fromJson(vData.toJson()).payments.length, 2);
    expect(vData.withPayment(paid(10), pRemove: true).rentOf('v', 2026), 65000);
    expect(vData.withoutUnit('v').payments, isEmpty);
    expect(RentPayment.fromJson('abîmé'), isNull);
    expect(RentPayment.fromJson({'unit': 'v'}), isNull);
  });
}
