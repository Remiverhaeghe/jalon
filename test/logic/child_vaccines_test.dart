import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/child_checkups.dart';
import 'package:jalon/logic/child_vaccines.dart';
import 'package:jalon/logic/profiles.dart';

void main() {
  group('vaccineDue', () {
    test('ajoute des mois à la naissance', () {
      expect(vaccineDue(DateTime(2026, 3, 10), 2), DateTime(2026, 5, 10));
      expect(vaccineDue(DateTime(2026, 11, 10), 3), DateTime(2027, 2, 10));
      expect(vaccineDue(DateTime(2026, 3, 10), 72), DateTime(2032, 3, 10));
    });

    test('ramène le jour au dernier du mois quand il est plus court', () {
      expect(vaccineDue(DateTime(2026, 12, 31), 2), DateTime(2027, 2, 28));
      expect(vaccineDue(DateTime(2027, 12, 31), 2), DateTime(2028, 2, 29));
      expect(vaccineDue(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 28));
    });
  });

  group('plannedVaccineSteps', () {
    test('un nouveau-né a tout le calendrier', () {
      final vSteps = plannedVaccineSteps(DateTime(2026, 12, 1), DateTime(2026, 12, 19));

      expect(vSteps, hasLength(vaccineSteps.length));
    });

    test('les étapes passées depuis plus de deux mois sont réputées faites', () {
      final vSteps = plannedVaccineSteps(DateTime(2026, 4, 1), DateTime(2026, 12, 19));

      expect(vSteps.first.ageMonths, 11);
      expect(vSteps.any((vStep) => vStep.ageMonths == 6), isFalse);
    });

    test('un enfant de cinq ans n\'a plus que le rappel de six ans et celui de onze ans', () {
      final vSteps = plannedVaccineSteps(DateTime(2021, 12, 1), DateTime(2026, 12, 19));

      expect([for (final vStep in vSteps) vStep.ageMonths], [72, 132]);
    });

    test('un adolescent n\'a plus rien', () {
      expect(plannedVaccineSteps(DateTime(2000, 1, 1), DateTime(2026, 12, 19)), isEmpty);
    });
  });

  test('un profil avec date de naissance est un enfant, et la date se range', () {
    final vChild = Profile(id: 'p', name: 'Léa', birthDate: DateTime(2024, 5, 3));

    expect(vChild.isChild, isTrue);
    expect(const Profile(id: 'q', name: 'Paul').isChild, isFalse);
    expect(Profile.fromJson(vChild.toJson())!.birthDate, DateTime(2024, 5, 3));
    expect(Profile.fromJson(const Profile(id: 'q', name: 'Paul').toJson())!.birthDate, isNull);
  });

  group('visites et bilans', () {
    test('les jours et les mois s\'additionnent à la naissance', () {
      final vBirth = DateTime(2026, 12, 25);

      expect(checkupDue(vBirth, checkupSteps[0]), DateTime(2027, 1, 2));
      expect(checkupDue(vBirth, checkupSteps[1]), DateTime(2027, 1, 8));
      expect(checkupDue(vBirth, checkupSteps[2]), DateTime(2027, 1, 25));
    });

    test('un nouveau-né a tout, un enfant de sept ans n\'a plus que les bilans dentaires', () {
      expect(
        plannedCheckups(DateTime(2026, 12, 1), DateTime(2026, 12, 19)),
        hasLength(checkupSteps.length),
      );
      final vLater = plannedCheckups(DateTime(2019, 12, 1), DateTime(2026, 12, 19));

      expect(vLater.every((vStep) => vStep.kind == CheckupKind.dental), isTrue);
      expect([for (final vStep in vLater) vStep.ageMonths], [108, 144, 180, 216]);
    });
  });
}
