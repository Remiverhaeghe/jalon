import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/work_contract.dart';

void main() {
  test('un CDI : essai, préavis, salaire mensuel et durée', () {
    final vContract = readWorkContract('''
CONTRAT DE TRAVAIL A DUREE INDETERMINEE
Article 3 : La période d'essai est fixée à trois (3) mois.
Article 5 : La rémunération brute mensuelle est de 2 450,50 euros brut par mois.
Article 6 : La durée du travail est de 35 heures par semaine.
Article 9 : En cas de rupture, le préavis est de deux mois.
''')!;

    expect(vContract.type, ContractType.cdi);
    expect(vContract.trialMonths, 3);
    expect(vContract.noticeMonths, 2);
    expect(vContract.monthlyGrossCents, 245050);
    expect(vContract.weeklyHours, 35);
    expect(vContract.endsOn, isNull);
  });

  test('un CDD avec salaire annuel, essai en semaines et fin de contrat', () {
    final vContract = readWorkContract('''
Contrat à durée déterminée conclu jusqu'au 30/06/2027.
La période d'essai est de 2 semaines.
Salaire de 30 000 € brut par an.
''')!;

    expect(vContract.type, ContractType.cdd);
    expect(vContract.trialMonths, 1);
    expect(vContract.monthlyGrossCents, 250000);
    expect(vContract.endsOn, DateTime(2027, 6, 30));
  });

  test('un texte sans rien de reconnu : null', () {
    expect(readWorkContract('Bonjour, voici une facture d\'électricité.'), isNull);
  });

  test('une durée hebdomadaire absurde est ignorée', () {
    expect(readWorkContract('durée du travail : 99 heures par semaine')?.weeklyHours, isNull);
  });

  test('la fin de l\'essai suit la date d\'entrée', () {
    const vContract = WorkContract(trialMonths: 4);

    expect(vContract.trialEnd(DateTime(2026, 11, 15)), DateTime(2027, 3, 15));
    expect(vContract.trialEnd(null), isNull);
    expect(const WorkContract().trialEnd(DateTime(2026)), isNull);
  });

  test('le contrat survit à l\'écriture JSON', () {
    final vBack = WorkContract.fromJson(
      const WorkContract(
        type: ContractType.cdd,
        trialMonths: 2,
        noticeMonths: 1,
        monthlyGrossCents: 200000,
        weeklyHours: 28,
      ).toJson(),
    );

    expect(vBack.type, ContractType.cdd);
    expect(vBack.trialMonths, 2);
    expect(vBack.noticeMonths, 1);
    expect(vBack.monthlyGrossCents, 200000);
    expect(vBack.weeklyHours, 28);
  });
}
