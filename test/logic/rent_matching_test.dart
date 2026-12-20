import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/rent_matching.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/rental_lease.dart';
import 'package:jalon/logic/rental_payments.dart';
import 'package:jalon/logic/statement.dart';

StatementLine _line(int pDay, int pMonth, int pCents) =>
    StatementLine(date: DateTime(2026, pMonth, pDay), label: 'VIR Test', cents: pCents);

void main() {
  final vLease = RentalLease(
    unitId: 'v',
    tenant: 'Locataire fictif',
    start: DateTime(2026, 2, 1),
    rentCents: 65000,
    chargesCents: 5000,
  );
  final vData = const RentalData(
    units: [RentalUnit(id: 'v', name: 'Studio')],
  ).withLease(vLease);

  test('une entrée du loyer ou du loyer avec charges se retrouve, une fois par mois', () {
    final vMatches = matchRentPayments([
      _line(3, 3, 70000),
      _line(5, 3, 70000),
      _line(4, 4, 65000),
      _line(4, 5, 12345),
      _line(4, 6, -70000),
    ], vData);

    expect(vMatches.map((pMatch) => pMatch.month), [DateTime(2026, 3), DateTime(2026, 4)]);
    expect(vMatches.first.line.date, DateTime(2026, 3, 3));
    expect(vMatches.first.payment.chargesCents, 5000);
  });

  test('un mois hors bail ou déjà noté reçu est écarté', () {
    final vPaid = vData.withPayment(
      RentPayment(
        unitId: 'v',
        month: DateTime(2026, 3),
        receivedOn: DateTime(2026, 3, 4),
        rentCents: 65000,
      ),
    );

    expect(matchRentPayments([_line(3, 3, 70000)], vPaid), isEmpty);
    expect(matchRentPayments([_line(3, 1, 70000)], vData), isEmpty);
    expect(
      matchRentPayments([
        _line(3, 9, 70000),
      ], vData.withLease(vLease.copyWith(end: DateTime(2026, 6, 30)))),
      isEmpty,
    );
  });
}
