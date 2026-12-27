import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/advances.dart';
import 'package:jalon/logic/loans.dart';
import 'package:jalon/logic/money_export.dart';
import 'package:jalon/logic/net_worth.dart';
import 'package:jalon/logic/savings.dart';

void main() {
  test('le CSV réunit comptes, crédits, avances et objectifs', () {
    final vCsv = moneyExportCsv(
      pHoldings: const [
        Holding(id: 'h', name: 'Compte test', kind: HoldingKind.blocked, cents: 150050),
      ],
      pLoans: [
        Loan(
          id: 'l',
          name: 'Prêt test',
          principalCents: 1000000,
          rateBp: 0,
          months: 100,
          firstPayment: DateTime(2026, 12, 1),
        ),
      ],
      pAdvances: [
        Advance(
          id: 'a',
          who: 'Proche test',
          label: '=Avance test',
          cents: 20000,
          date: DateTime(2026, 11, 1),
          repaidCents: 5000,
        ),
      ],
      pGoals: const [
        SavingsGoal(id: 's', name: 'Projet test', targetCents: 500000, savedCents: 120000),
      ],
      pNow: DateTime(2026, 12, 27),
    );
    final vLines = vCsv.split('\n');

    expect(vLines.first, 'type;nom;montant;detail');
    expect(vLines[1], 'compte;Compte test;1500,50;bloque');
    expect(vLines[2], startsWith('credit;Prêt test;'));
    expect(vLines[2], contains('mensualite 100,00'));
    expect(vLines[3], "avance;'=Avance test;150,00;Proche test");
    expect(vLines[4], 'epargne;Projet test;1200,00;objectif 5000,00');
  });

  test('sans rien de saisi, seul l\'en-tête reste', () {
    expect(
      moneyExportCsv(
        pHoldings: const [],
        pLoans: const [],
        pAdvances: const [],
        pGoals: const [],
        pNow: DateTime(2026, 12, 27),
      ),
      'type;nom;montant;detail',
    );
  });
}
