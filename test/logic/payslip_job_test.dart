import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/payslip_codec.dart';
import 'package:jalon/logic/payslip_job.dart';
import 'package:jalon/logic/payslip_reader.dart';
import 'package:jalon/state/job_store.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';

const _bulletin = '''
HIDDEN##BULLETIN
SASU EXEMPLE SYSTEME                                         
1 rue de l'Exemple                                                      BULLETIN DE SALAIRE
59000 LILLE                                                             Période : Avril 2026
Matricule : 00001
Emploi : Consultant fictif                                    Madame Test PERSONNE
Statut professionnel : Cadre
Position : 2.1                                                 1 rue Exemple
Coefficient : 120
Entrée : 15/03/2023
Convention collective : Bureaux d'études fictifs
          Salaire de base                     151.67     12.3456                         1 872.34
          Salaire brut                                                                    1 872.34
          Net payé                                                                        1 543.21
               Heures         Heures suppl.         Brut          Plafond S.S.      Net imposable Ch. patronales         Coût Global
Mensuel             151.67                          1 872.34          3 925.00            1 750.10            600.00          2 472.34
Annuel              606.68                          7 489.36         15 700.00            7 000.40          2 400.00          9 889.36
''';

void main() {
  final vApril = DateTime(2026, 4, 17);

  test('un tableau à en-têtes donne l\'emploi, le statut et l\'entrée sous leur colonne', () {
    const vText = '''
ASSOCIATION EXEMPLE ATELIERS
N° Sécurité sociale   Matricule      Entrée        Horaire contrat
123456789012345       000111         01/10/2010     121.34
        Emploi                    Qualification         Statut
 OUVRIER ATELIER                                          Ouvrier
''';

    final vJob = readPayslipJob(vText, DateTime(2024, 8))!;

    expect(vJob.employer, 'ASSOCIATION EXEMPLE ATELIERS');
    expect(vJob.title, 'OUVRIER ATELIER');
    expect(vJob.status, 'Ouvrier');
    expect(vJob.enteredOn, DateTime(2010, 10));
  });

  test('le poste se lit sans la colonne d\'à côté', () {
    final vJob = readPayslipJob(_bulletin, vApril)!;

    expect(vJob.employer, 'SASU EXEMPLE SYSTEME');
    expect(vJob.title, 'Consultant fictif');
    expect(vJob.status, 'Cadre');
    expect(vJob.position, '2.1');
    expect(vJob.coefficient, '120');
    expect(vJob.convention, "Bureaux d'études fictifs");
    expect(vJob.enteredOn, DateTime(2023, 3, 15));
    expect(vJob.asOf, DateTime(2026, 4));
    expect(vJob.seniorityMonths(DateTime(2026, 4, 17)), 37);
    expect(vJob.seniorityMonths(DateTime(2026, 4, 10)), 36);
    expect(vJob.seniorityMonths(DateTime(2020, 1, 1)), isNull);
  });

  test('rien n\'est lu sur un texte sans poste', () {
    expect(readPayslipJob('Facture de plomberie', vApril), isNull);
  });

  test('les totaux du mois et de l\'année se lisent depuis la fin de la ligne', () {
    final vSlip = readPayslip(_bulletin, vApril)!;

    expect(vSlip.grossCents, 187234);
    expect(vSlip.taxableCents, 175010);
    expect(vSlip.employerCostCents, 247234);
    expect(vSlip.yearGrossCents, 748936);
    expect(vSlip.yearTaxableCents, 700040);
    final vBack = payslipFromJson(payslipToJson(vSlip))!;
    expect(vBack.taxableCents, 175010);
    expect(vBack.yearTaxableCents, 700040);
    expect(vBack.employerCostCents, 247234);
  });

  test('un changement de coefficient ou de statut se repère', () {
    final vOld = readPayslipJob(_bulletin, DateTime(2026, 4))!;
    final vNew = JobFacts(
      asOf: DateTime(2026, 6),
      employer: vOld.employer,
      title: vOld.title,
      status: 'Cadre',
      position: '3.1',
      coefficient: '150',
      convention: vOld.convention,
    );

    expect(vNew.changesFrom(vOld), [JobChange.position, JobChange.coefficient]);
    expect(vOld.toJson()['coefficient'], '120');
    expect(JobFacts.fromJson(vOld.toJson()).enteredOn, DateTime(2023, 3, 15));
    expect(JobFacts(asOf: DateTime(2026)).isEmpty, isTrue);
  });

  test('le poste le plus récent est gardé, un ancien bulletin ne le remplace pas', () async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    final vApr = readPayslipJob(_bulletin, DateTime(2026, 4))!;
    final vFeb = JobFacts(asOf: DateTime(2026, 2), title: 'Autre poste');

    expect(vSettings.jobOf(''), isNull);
    expect(await vSettings.setJob('', vApr), isTrue);
    expect(await vSettings.setJob('', vFeb), isFalse);
    expect(vSettings.jobOf('')!.title, 'Consultant fictif');
    expect(vSettings.jobOf('autre'), isNull);
    expect(vSettings.previousJobOf(''), isNull);
    final vJune = JobFacts(
      asOf: DateTime(2026, 6),
      employer: vApr.employer,
      title: vApr.title,
      status: vApr.status,
      position: '3.1',
      coefficient: '150',
      convention: vApr.convention,
    );
    expect(await vSettings.setJob('', vJune), isTrue);
    expect(vSettings.previousJobOf('')!.coefficient, '120');
    expect(vSettings.jobOf('')!.coefficient, '150');
  });

  test('un coefficient diffère si le texte change, pas la casse ou les espaces', () {
    expect(coefficientDiffers('120', '130'), isTrue);
    expect(coefficientDiffers('Groupe C', 'groupe c'), isFalse);
    expect(coefficientDiffers('1 20', '120'), isFalse);
    expect(coefficientDiffers(null, '120'), isFalse);
    expect(coefficientDiffers('120', ' '), isFalse);
  });
}
