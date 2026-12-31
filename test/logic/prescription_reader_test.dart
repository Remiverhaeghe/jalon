import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/child_prescriptions.dart';
import 'package:jalon/logic/prescription_reader.dart';

void main() {
  final vNow = DateTime(2026, 4, 1);

  test('une ordonnance donne traitements, durée, renouvellements et date', () {
    const vText =
        'Dr Exemple Martin  RPPS 00000000000\n'
        'Le 12/03/2026\n'
        'Patient : Alex Exemple, né le 01/02/1990\n'
        'DOLIPRANE 500 mg\n'
        '1 comprimé 3 fois par jour pendant 3 mois\n'
        'Amoxicilline 1 g\n'
        'À renouveler 2 fois\n';

    final vReading = readPrescription(vText, vNow);

    expect(vReading.treatments, ['Doliprane', 'Amoxicilline']);
    expect(vReading.months, 3);
    expect(vReading.renewals, 2);
    expect(vReading.date, DateTime(2026, 3, 12));
    expect(vReading.isEmpty, isFalse);
  });

  test('un texte sans rien de lisible est vide', () {
    expect(readPrescription('', vNow).isEmpty, isTrue);
    expect(readPrescription('Bonjour, merci de votre visite.', vNow).isEmpty, isTrue);
  });

  test('la durée se ramène à une durée proposée', () {
    expect(readPrescriptionMonths('pendant 30 jours'), 1);
    expect(readPrescriptionMonths('pendant 8 semaines'), 2);
    expect(readPrescriptionMonths('pendant 5 mois'), 6);
    expect(readPrescriptionMonths('traitement pour un an'), 12);
    expect(readPrescriptionMonths('au besoin'), isNull);
  });

  test('les renouvellements se lisent en chiffres ou en lettres', () {
    expect(readPrescriptionRenewals('renouvelable trois fois'), 3);
    expect(readPrescriptionRenewals('à renouveler 4 fois'), 4);
    expect(readPrescriptionRenewals('2 renouvellements'), 2);
    expect(readPrescriptionRenewals('à renouveler'), isNull);
  });

  test('la date écarte les naissances, le futur et les jours impossibles', () {
    expect(readPrescriptionDate('le 3 avril 2025', vNow), DateTime(2025, 4, 3));
    expect(readPrescriptionDate('né le 01/02/1990', vNow), isNull);
    expect(readPrescriptionDate('le 01/01/2030', vNow), isNull);
    expect(readPrescriptionDate('le 31/02/2026', vNow), isNull);
    expect(readPrescriptionDate('le 05.03.26', vNow), DateTime(2026, 3, 5));
  });

  test('les lignes sans dose ou administratives ne sont pas des traitements', () {
    expect(readPrescriptionTreatments('Docteur Exemple 500 mg\nTel 0102030405\nDoliprane 500 mg'), [
      'Doliprane',
    ]);
    expect(
      readPrescriptionTreatments(
        'A 5 mg\nDoliprane 500 mg\nDOLIPRANE 500 mg\nB 1 g\nSpasfon 80 mg\nTiorfan 10 mg',
      ),
      ['Doliprane', 'Spasfon', 'Tiorfan'],
    );
  });

  test('les étapes d\'une ordonnance renouvelable finissent par revoir le médecin', () {
    final vSteps = prescriptionSteps(DateTime(2026, 3, 12), 3, 2, DateTime(2026, 3, 12));

    expect(vSteps.map((pStep) => pStep.end), [
      DateTime(2026, 6, 12),
      DateTime(2026, 9, 12),
      DateTime(2026, 12, 12),
    ]);
    expect(vSteps.map((pStep) => pStep.last), [false, false, true]);
    expect(vSteps.first.reminder, DateTime(2026, 6, 5));
  });

  test('les périodes déjà finies sont écartées', () {
    final vSteps = prescriptionSteps(DateTime(2026, 3, 12), 3, 2, DateTime(2026, 10, 1));

    expect(vSteps, hasLength(1));
    expect(vSteps.single.last, isTrue);
  });
}
