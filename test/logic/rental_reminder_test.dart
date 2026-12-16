import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/agenda.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/rental_reminder.dart';

void main() {
  test('le département donne la zone de la date limite', () {
    expect(DeclarationZone.ofDepartment('01'), DeclarationZone.first);
    expect(DeclarationZone.ofDepartment('19'), DeclarationZone.first);
    expect(DeclarationZone.ofDepartment('20'), DeclarationZone.second);
    expect(DeclarationZone.ofDepartment('2a'), DeclarationZone.second);
    expect(DeclarationZone.ofDepartment('2B'), DeclarationZone.second);
    expect(DeclarationZone.ofDepartment('54'), DeclarationZone.second);
    expect(DeclarationZone.ofDepartment(' 59 '), DeclarationZone.third);
    expect(DeclarationZone.ofDepartment('974'), DeclarationZone.third);
    expect(DeclarationZone.ofDepartment('?'), DeclarationZone.third);
    expect(DeclarationZone.ofDepartment('0'), DeclarationZone.third);
  });

  test('les dates de 2026 sont celles du calendrier officiel', () {
    expect(declarationDeadline(2026, DeclarationZone.first), DateTime(2026, 5, 21));
    expect(declarationDeadline(2026, DeclarationZone.second), DateTime(2026, 5, 28));
    expect(declarationDeadline(2026, DeclarationZone.third), DateTime(2026, 6, 4));
    expect(declarationDeadline(2027, DeclarationZone.first), DateTime(2027, 5, 20));
  });

  test('la prochaine date limite passe à l\'an prochain une fois celle de l\'année dépassée', () {
    expect(
      nextDeclarationDeadline(DateTime(2026, 5, 21, 20), DeclarationZone.first),
      DateTime(2026, 5, 21),
    );
    expect(
      nextDeclarationDeadline(DateTime(2026, 5, 22), DeclarationZone.first),
      DateTime(2027, 5, 20),
    );
  });

  test('le rappel est un entretien annuel qui tombe sur la prochaine date limite', () {
    final vItem = declarationReminder(
      pId: 'r',
      pName: 'Déclarer',
      pNote: 'Note',
      pNow: DateTime(2026, 12, 6),
      pZone: DeclarationZone.third,
    );

    expect(vItem.family, DueFamily.upkeep);
    expect(vItem.everyMonths, 12);
    expect(vItem.remindDays, [30, 7]);
    expect(vItem.note, 'Note');
    expect(nextMaintenance(vItem), DateTime(2027, 6, 3));
  });
}
