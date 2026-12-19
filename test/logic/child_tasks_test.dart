import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/child_tasks.dart';

void main() {
  final vNow = DateTime(2026, 12, 6);

  List<ChildTask> tasksOf(DateTime pBirth) => [
    for (final vPlanned in plannedChildTasks(pBirth, vNow)) vPlanned.task,
  ];

  test('un nouveau-né : naissance, Caf, mutuelle, garde, école et carte d\'identité', () {
    final vPlanned = plannedChildTasks(DateTime(2026, 11, 20), vNow);

    expect(vPlanned.map((v) => v.task), [
      ChildTask.birthDeclaration,
      ChildTask.familyBenefits,
      ChildTask.healthInsurance,
      ChildTask.childcare,
      ChildTask.schoolEnrolment,
      ChildTask.idCard,
    ]);
    expect(vPlanned.first.due, DateTime(2026, 11, 25));
    expect(vPlanned[1].due, DateTime(2026, 12, 20));
    expect(vPlanned[4].due, DateTime(2029, 4));
    expect(vPlanned.last.due, isNull);
  });

  test(
    'les démarches de la naissance se terminent après trois mois et un délai dépassé s\'oublie',
    () {
      // Né il y a 5 mois : plus de naissance, Caf ni mutuelle
      expect(tasksOf(DateTime(2026, 7, 1)), [
        ChildTask.childcare,
        ChildTask.schoolEnrolment,
        ChildTask.idCard,
      ]);
      // Né il y a 70 jours : la déclaration (5 jours) est dépassée de plus de 60 jours
      expect(tasksOf(DateTime(2026, 9, 27)), isNot(contains(ChildTask.birthDeclaration)));
    },
  );

  test('à l\'école : assurance scolaire dès 2 ans, certificat de sport dès 5 ans', () {
    final vAt4 = tasksOf(DateTime(2022, 5, 10));
    expect(vAt4, [ChildTask.idCard, ChildTask.schoolInsurance]);

    final vAt6 = plannedChildTasks(DateTime(2020, 12, 1), vNow);
    expect(vAt6.map((v) => v.task), [
      ChildTask.idCard,
      ChildTask.schoolInsurance,
      ChildTask.sportCertificate,
    ]);
    expect(vAt6.last.due, DateTime(2027, 9));
  });

  test('la rentrée est le 1er septembre de cette année tant qu\'il n\'est pas passé', () {
    expect(nextSchoolYearStart(DateTime(2026, 6, 15)), DateTime(2026, 9));
    expect(nextSchoolYearStart(DateTime(2026, 9)), DateTime(2026, 9));
    expect(nextSchoolYearStart(DateTime(2026, 9, 2)), DateTime(2027, 9));
  });
}
