import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/net_worth.dart';
import 'package:jalon/logic/savings_statement_reader.dart';

void main() {
  test('un relevé de PEE donne le produit, la valeur et la date', () {
    const vText =
        'Relevé de compte PEE\nSituation au 30/06/2026\n'
        'Total de votre épargne : 12 345,67 €';

    final vRead = readSavingsStatement(vText)!;

    expect(vRead.plan, 'PEE');
    expect(vRead.place, HoldingPlace.employeeSavings);
    expect(vRead.cents, 1234567);
    expect(vRead.asOf, DateTime(2026, 6, 30));
  });

  test('le produit se reconnaît : PERCO, PER, PEA et compte-titres', () {
    String? plan(String pName) =>
        readSavingsStatement('Relevé $pName\nValeur totale : 100,00 €')?.plan;

    expect(plan('PERCO'), 'PERCO');
    expect(plan('du plan d\'épargne retraite'), 'PER');
    expect(plan('de votre PEA'), 'PEA');
    expect(plan('de votre compte-titres'), 'CTO');
    expect(
      readSavingsStatement('Relevé PEA\nValeur totale : 100,00 €')!.place,
      HoldingPlace.stocks,
    );
  });

  test('sans produit, sans valeur ou avec une valeur nulle, rien n\'est lu', () {
    expect(readSavingsStatement('Valeur totale : 100,00 €'), isNull);
    expect(readSavingsStatement('Relevé PEE\nsans montant'), isNull);
    expect(readSavingsStatement('Relevé PEE\nValeur totale : 0,00 €'), isNull);
  });

  test('sans date, la date reste vide', () {
    expect(readSavingsStatement('Relevé PEE\nValeur totale : 50,00 €')!.asOf, isNull);
  });
}
