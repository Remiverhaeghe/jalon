import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_categories.dart';
import 'package:jalon/logic/statement_transfers.dart';

StatementLine _line(int pDay, String pLabel, int pCents) =>
    StatementLine(date: DateTime(2026, 11, pDay), label: pLabel, cents: pCents);

void main() {
  test('un virement entre deux comptes sort de l\'analyse, une fois par paire', () {
    final vSplit = splitTransfers([
      _line(2, 'VIR COMPTE COURANT', -30000),
      _line(3, 'VIR RECU COMPTE COURANT', 30000),
      _line(5, 'Salaire fictif', 200000),
      _line(6, 'Carrefour', -4000),
    ]);

    expect(vSplit.kept.map((pLine) => pLine.label), ['Salaire fictif', 'Carrefour']);
    expect(vSplit.movedCents, 30000);
    expect(vSplit.pairCount, 1);
  });

  test('deux montants opposés sans mot de virement restent des opérations', () {
    final vSplit = splitTransfers([
      _line(2, 'Boulangerie', -1500),
      _line(2, 'Remboursement', 1500),
    ]);

    expect(vSplit.kept, hasLength(2));
    expect(vSplit.movedCents, 0);
  });

  test('au-delà de quatre jours, ce n\'est plus le même virement', () {
    final vSplit = splitTransfers([_line(1, 'VIR EPARGNE', -10000), _line(10, 'VIR RECU', 10000)]);

    expect(vSplit.kept, hasLength(2));
  });

  test('chaque entrée n\'est appariée qu\'une fois', () {
    final vSplit = splitTransfers([
      _line(2, 'VIR A', -5000),
      _line(2, 'VIR B', -5000),
      _line(3, 'VIR RECU', 5000),
    ]);

    expect(vSplit.pairCount, 1);
    expect(vSplit.kept, hasLength(1));
  });

  test('l\'épargne nette compte les versements et retire les reprises', () {
    final vSplit = splitTransfers([
      _line(2, 'VIR LIVRET A', -20000),
      _line(9, 'VIR ASSURANCE VIE', -10000),
      _line(15, 'VIR LIVRET A', 4000),
      _line(16, 'Carrefour', -3000),
    ]);

    expect(vSplit.savedCents, 26000);
  });

  test('une reprise d\'épargne n\'est pas un revenu', () {
    final vLines = [_line(15, 'VIR LIVRET A', 40000), _line(16, 'Salaire fictif', 200000)];

    expect(incomeCents(vLines), 200000);
  });

  test('un virement interne seul, choisi par l\'utilisateur, sort aussi de l\'analyse', () {
    final vSplit = splitTransfers(
      [_line(2, 'VIR COMPTE FICTIF', -50000), _line(3, 'Carrefour', -4000)],
      pOverrides: {merchantKey('VIR COMPTE FICTIF'): StatementCategory.transfer},
    );

    expect(vSplit.kept.single.label, 'Carrefour');
    expect(vSplit.movedCents, 50000);
  });

  test('« virement interne » dans le libellé suffit', () {
    final vSplit = splitTransfers([_line(2, 'VIREMENT INTERNE VERS COMPTE B', -20000)]);

    expect(vSplit.kept, isEmpty);
    expect(vSplit.movedCents, 20000);
  });
}
