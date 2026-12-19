import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/rental_lease.dart';
import 'package:jalon/logic/vacancy.dart';

void main() {
  const vUnit = RentalUnit(id: 'u', name: 'Studio test');
  final vNow = DateTime(2026, 12, 19, 10);

  RentalData data(List<RentalLease> pLeases) => RentalData(units: const [vUnit], leases: pLeases);

  RentalLease lease(DateTime pStart, DateTime? pEnd, {int rent = 60000}) =>
      RentalLease(unitId: 'u', tenant: 'Locataire test', start: pStart, end: pEnd, rentCents: rent);

  test('depuis la fin du dernier bail, les jours et le loyer non perçu se comptent', () {
    final vVacancy = vacancyOf(
      data([lease(DateTime(2024, 1, 1), DateTime(2026, 11, 18))]),
      vUnit,
      vNow,
    );

    expect(vVacancy, isNotNull);
    expect(vVacancy!.since, DateTime(2026, 11, 19));
    expect(vVacancy.days, 30);
    expect(vVacancy.lostRentCents, (60000 * 12 * 30 / 365).round());
  });

  test('le dernier bail terminé fait foi parmi plusieurs', () {
    final vVacancy = vacancyOf(
      data([
        lease(DateTime(2020, 1, 1), DateTime(2022, 6, 30)),
        lease(DateTime(2022, 7, 1), DateTime(2026, 12, 9), rent: 50000),
      ]),
      vUnit,
      vNow,
    );

    expect(vVacancy!.since, DateTime(2026, 12, 10));
    expect(vVacancy.days, 9);
  });

  test('un bail en cours, un bail à venir ou sans fin : aucune vacance', () {
    expect(vacancyOf(data([lease(DateTime(2025, 1, 1), null)]), vUnit, vNow), isNull);
    expect(
      vacancyOf(data([lease(DateTime(2024, 1, 1), DateTime(2027, 1, 31))]), vUnit, vNow),
      isNull,
    );
    expect(
      vacancyOf(
        data([
          lease(DateTime(2024, 1, 1), DateTime(2026, 6, 30)),
          lease(DateTime(2027, 1, 1), null),
        ]),
        vUnit,
        vNow,
      ),
      isNull,
    );
  });

  test('sans aucun bail saisi, on ne devine pas une vacance', () {
    expect(vacancyOf(data(const []), vUnit, vNow), isNull);
  });

  test('un bail fini hier n\'a pas encore de jour vacant', () {
    expect(
      vacancyOf(data([lease(DateTime(2024, 1, 1), DateTime(2026, 12, 18))]), vUnit, vNow),
      isNull,
    );
  });
}
