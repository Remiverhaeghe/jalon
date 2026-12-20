import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/landlord_calendar.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/rental_lease.dart';

RentalLease _lease(
  String pUnit, {
  DateTime? pEnd,
  double? pIrl,
  DateTime? pInsurance,
  int pDeposit = 0,
}) => RentalLease(
  unitId: pUnit,
  tenant: 'Locataire $pUnit',
  start: DateTime(2025, 9, 1),
  rentCents: 65000,
  depositCents: pDeposit,
  irl: pIrl,
  end: pEnd,
  tenantInsuranceUntil: pInsurance,
);

void main() {
  final vNow = DateTime(2026, 12, 6, 10);

  test('un bail en cours donne la révision et l\'assurance, dans l\'ordre des dates', () {
    final vData = const RentalData().withLease(
      _lease('a', pIrl: 142.06, pInsurance: DateTime(2026, 12, 31)),
    );

    final vEvents = landlordCalendar(vData, vNow);

    expect(vEvents.map((pEvent) => pEvent.kind), [
      LandlordEventKind.insurance,
      LandlordEventKind.revision,
    ]);
    expect(vEvents.last.date, DateTime(2027, 9, 1));
  });

  test('un bail fini donne sa fin et le dépôt à rendre, sans révision ni assurance', () {
    final vData = const RentalData().withLease(
      _lease('b', pEnd: DateTime(2026, 11, 15), pIrl: 142.06, pDeposit: 65000),
    );

    final vEvents = landlordCalendar(vData, vNow);

    expect(vEvents.map((pEvent) => pEvent.kind), [
      LandlordEventKind.leaseEnd,
      LandlordEventKind.depositDeadline,
    ]);
    expect(vEvents.last.date, DateTime(2026, 12, 15));
  });

  test('trop ancien, trop lointain ou sans dépôt : rien', () {
    final vOld = const RentalData().withLease(
      _lease('c', pEnd: DateTime(2026, 6, 1), pDeposit: 65000),
    );
    final vNoDeposit = const RentalData().withLease(_lease('d', pEnd: DateTime(2027, 3, 1)));

    expect(landlordCalendar(vOld, vNow), isEmpty);
    expect(landlordCalendar(vNoDeposit, vNow).single.kind, LandlordEventKind.leaseEnd);
    expect(
      landlordCalendar(
        const RentalData().withLease(_lease('e', pIrl: 142.06)),
        vNow,
        pHorizonDays: 30,
      ),
      isEmpty,
    );
  });
}
