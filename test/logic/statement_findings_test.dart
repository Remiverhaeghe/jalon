import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_findings.dart';

StatementLine line(int pDay, String pLabel, int pCents) =>
    StatementLine(date: DateTime(2026, 11, pDay), label: pLabel, cents: pCents);

void main() {
  final vLines = [
    line(3, 'PRLV SEPA ASSURANCE AUTO MAIFTEST', -4590),
    line(5, 'PRLV SEPA ORANGE TESTCO', -3999),
    line(5, 'CB CARREFOUR TEST', -4210),
    line(7, 'PRLV DGFIP IMPOT REVENU', -12000),
    line(8, 'PRLV SEPA ECH PRET TESTBANK', -80000),
    line(10, 'VIR SEPA SALAIRE EXEMPLE CONSEIL 11/2026', 250000),
    line(12, 'VIR SEPA SALAIRE NOVEMBRE', 100),
  ];

  test('un relevé donne ses prélèvements sûrs et l\'employeur du salaire', () {
    final vFound = findInStatement(vLines);

    expect(vFound.debits.map((pDebit) => pDebit.cents), unorderedEquals([4590, 3999]));
    expect(vFound.employer, 'Exemple conseil');
    expect(vFound.salaryDate, DateTime(2026, 11, 10));
    expect(vFound.isEmpty, isFalse);
  });

  test('ni impôt, ni prêt, ni carte ne deviennent un abonnement', () {
    final vKeys = findInStatement(vLines).debits.map((pDebit) => pDebit.key).join(' ');

    expect(vKeys.contains('dgfip'), isFalse);
    expect(vKeys.contains('pret'), isFalse);
    expect(vKeys.contains('carrefour'), isFalse);
  });

  test('un relevé sans rien de sûr est vide', () {
    expect(findInStatement([line(1, 'CB BOULANGERIE', -250)]).isEmpty, isTrue);
    expect(findInStatement(const []).isEmpty, isTrue);
  });

  test('le même prélèvement deux fois ne compte qu\'une fois, le plus récent', () {
    final vFound = findInStatement([
      line(3, 'PRLV SEPA ORANGE TESTCO', -3999),
      line(20, 'PRLV SEPA ORANGE TESTCO', -3999),
    ]);

    expect(vFound.debits, hasLength(1));
    expect(vFound.debits.single.date, DateTime(2026, 11, 20));
  });

  test('un abonnement mensuel part du prélèvement et le déjà suivi est écarté', () {
    final vFound = findInStatement(vLines);
    final vOrange = vFound.debits.firstWhere((pDebit) => pDebit.cents == 3999);
    final vItem = itemFromDebit(vOrange, '1');

    expect(vItem.family, DueFamily.subscription);
    expect(vItem.amountCents, 3999);
    expect(vItem.period, BillingPeriod.monthly);
    expect(vItem.renewal, DateTime(2026, 12, 5));
    expect(untrackedDebits(vFound, const []), hasLength(2));
    expect(untrackedDebits(vFound, [vItem]), hasLength(1));
  });

  test('l\'employeur ignore les mots du virement, les dates et les numéros', () {
    expect(employerFromLabel('VIR SALAIRE NOVEMBRE 2026'), isNull);
    expect(employerFromLabel('VIREMENT SEPA RECU PAIE SAS TEST 123'), 'Sas test');
    expect(employerFromLabel('SALAIRE'), isNull);
  });
}
