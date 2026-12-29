import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/loan_schedule_reader.dart';

String _table() {
  String row(String pDate, String pDue, String pCapital, String pInterest) =>
      '     $pDate        $pDue        $pCapital        $pInterest        5,00        500,00';

  return [
    ' CIC IMMO Prêt modulable 11111 22222 33333333333',
    ' Devise :                    EUR',
    ' Crédit accordé :            100000,00 EUR',
    ' Encours (hors incidents non régularisés) : 90000,00 EUR',
    ' Taux fixe actuel (hors assurance) :        2,50 %',
    ' Date            Capital dû            Capital         Intérêts      Assurance    Echéance',
    row('05/01/2027', '90000,00', '300,00', '195,00'),
    row('05/02/2027', '89700,00', '301,00', '194,00'),
    row('05/02/2027', '89700,00', '301,00', '194,00'),
    row('05/03/2027', '89399,00', '302,00', '193,00'),
  ].join('\n');
}

void main() {
  test('un tableau d\'amortissement donne le capital, le taux, la durée et la mensualité', () {
    final vResult = readLoanSchedule(_table())!;

    expect(vResult.name, 'CIC IMMO Prêt modulable');
    expect(vResult.principalCents, 9000000);
    expect(vResult.rateBp, 250);
    expect(vResult.months, 3);
    expect(vResult.firstPayment, DateTime(2027, 1, 5));
    expect(vResult.monthlyCents, 50000);
    expect(vResult.insuranceCents, 1500);
    expect(vResult.interestCents, 58200);
  });

  test('un texte sans taux, sans crédit accordé ou sans ligne n\'est pas un tableau', () {
    expect(readLoanSchedule('Facture d\'électricité'), isNull);
    expect(readLoanSchedule(_table().replaceAll('Taux fixe actuel', 'Taux')), isNull);
    expect(readLoanSchedule(_table().replaceAll('Crédit accordé', 'Montant')), isNull);
    expect(
      readLoanSchedule(' Crédit accordé : 1,00 EUR\n Taux fixe actuel : 2,50 %\n rien'),
      isNull,
    );
  });

  test('un taux à une décimale se lit en points de base', () {
    final vResult = readLoanSchedule(_table().replaceAll('2,50 %', '3,5 %'))!;

    expect(vResult.rateBp, 350);
  });
}
