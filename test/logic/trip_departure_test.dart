import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/trip_departure.dart';
import 'package:jalon/logic/trip_plan.dart';
import 'package:jalon/logic/trips.dart';

void main() {
  test('les numéros utiles suivent la zone', () {
    expect(usefulNumbers(TripZone.france).map((pOne) => pOne.$2), ['112', '15', '17', '18']);
    expect(usefulNumbers(TripZone.europe).single.$2, '112');
    expect(usefulNumbers(TripZone.world), isEmpty);
  });

  test('les réservations à payer passent avant celles déjà payées', () {
    final vTrip = Trip(
      id: 't',
      destination: 'Rome',
      start: DateTime(2027, 5, 1),
      end: DateTime(2027, 5, 8),
      expenses: const [
        TripExpense(id: 'a', label: 'Vols', cents: 30000),
        TripExpense(id: 'b', label: 'Hôtel', cents: 50000, planned: true),
      ],
    );

    expect([for (final vOne in tripReservations(vTrip)) vOne.id], ['b', 'a']);
  });
}
