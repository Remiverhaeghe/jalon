import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/rent_receipt.dart';
import 'package:jalon/logic/rental_lease.dart';
import 'package:jalon/logic/rental_payments.dart';

void main() {
  final vLease = RentalLease(
    unitId: 'v',
    tenant: 'Locataire fictif',
    start: DateTime(2026, 3, 15),
    end: DateTime(2026, 8, 20),
    rentCents: 60000,
    chargesCents: 4000,
  );
  RentPayment paid(int pMonth, {int pRent = 60000}) => RentPayment(
    unitId: 'v',
    month: DateTime(2026, pMonth),
    receivedOn: DateTime(2026, pMonth, 5),
    rentCents: pRent,
    chargesCents: 4000,
  );

  test('la quittance reprend ce qui a été reçu et le jour du paiement', () {
    final vReceipt = rentReceipt(vLease, [paid(5, pRent: 61000)], DateTime(2026, 5, 18))!;

    expect(vReceipt.month, DateTime(2026, 5));
    expect(vReceipt.from, DateTime(2026, 5));
    expect(vReceipt.to, DateTime(2026, 5, 31));
    expect(vReceipt.rentCents, 61000);
    expect(vReceipt.totalCents, 65000);
    expect(vReceipt.receivedOn, DateTime(2026, 5, 5));
    expect(vReceipt.fileName, 'quittance-2026-05.pdf');
  });

  test('le premier et le dernier mois suivent les dates du bail', () {
    expect(rentReceipt(vLease, [paid(3)], DateTime(2026, 3))!.from, DateTime(2026, 3, 15));
    expect(rentReceipt(vLease, [paid(8)], DateTime(2026, 8))!.to, DateTime(2026, 8, 20));
  });

  test('pas de quittance pour un mois impayé ou hors du bail', () {
    expect(rentReceipt(vLease, const [], DateTime(2026, 5)), isNull);
    expect(rentReceipt(vLease, [paid(2)], DateTime(2026, 2)), isNull);
    expect(rentReceipt(vLease, [paid(9)], DateTime(2026, 9)), isNull);
  });

  test('les quittances de l\'année ne couvrent que les mois payés', () {
    final vReceipts = yearReceipts(vLease, [paid(4), paid(6), paid(9)], 2026);

    expect([for (final vReceipt in vReceipts) vReceipt.month.month], [4, 6]);
  });
}
