import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/child_prescriptions.dart';

void main() {
  test('la fin tombe au même jour du mois voulu, sans dépasser la fin du mois', () {
    expect(prescriptionEnd(DateTime(2026, 12, 19), 3), DateTime(2027, 3, 19));
    expect(prescriptionEnd(DateTime(2026, 11, 30), 3), DateTime(2027, 2, 28));
  });

  test('le rappel vient une semaine avant, même en changeant de mois', () {
    expect(prescriptionReminder(DateTime(2026, 12, 19), 3), DateTime(2027, 3, 12));
    expect(prescriptionReminder(DateTime(2026, 12, 3), 1), DateTime(2026, 12, 27));
    expect(prescriptionReminder(DateTime(2026, 12, 3), 1).isBefore(DateTime(2027, 1, 3)), isTrue);
  });

  test('le repère du mois est sur deux chiffres', () {
    expect(prescriptionStamp(DateTime(2027, 3, 19)), '03/2027');
    expect(prescriptionMonths, [1, 2, 3, 6, 12]);
  });
}
