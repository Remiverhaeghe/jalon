import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/rent_receipt_reader.dart';
import 'package:jalon/logic/rental_lease.dart';

RentalLease _lease(String pUnit, String pTenant) =>
    RentalLease(unitId: pUnit, tenant: pTenant, start: DateTime(2026), rentCents: 65000);

void main() {
  const vText = '''
Quittance de loyer de novembre 2026
Locataire : Camille Exemple
Loyer : 650,00 €
Charges : 50,00 €
Total : 700,00 €
''';

  test('une quittance donne le loyer et les charges, pas le total', () {
    final vReading = readRentReceipt(vText)!;

    expect(vReading.rentCents, 65000);
    expect(vReading.chargesCents, 5000);
  });

  test('sans ligne de loyer, rien n\'est lu', () {
    expect(readRentReceipt('Quittance\nTotal : 700,00 €'), isNull);
  });

  test('sans charges, elles valent zéro', () {
    expect(readRentReceipt('Loyer 480,00 €')!.chargesCents, 0);
  });

  test('le bail se retrouve au nom du locataire, et seulement s\'il est seul', () {
    final vLeases = [_lease('a', 'Camille Exemple'), _lease('b', 'Robin Autre')];

    expect(leaseForReceipt(vText, vLeases)!.unitId, 'a');
    expect(leaseForReceipt('Quittance sans nom', vLeases), isNull);
    expect(
      leaseForReceipt(vText, [_lease('a', 'Camille Exemple'), _lease('c', 'Exemple Camille')]),
      isNull,
    );
    expect(leaseForReceipt(vText, [_lease('d', 'Ab')]), isNull);
  });
}
