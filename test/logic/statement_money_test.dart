import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_money.dart';

StatementLine line(int pYear, int pMonth, int pDay, String pLabel, int pCents) =>
    StatementLine(date: DateTime(pYear, pMonth, pDay), label: pLabel, cents: pCents);

void main() {
  test('le tableau mois par mois donne entrées, dépenses et reste, sans compter l\'épargne', () {
    final vRows = monthlyTable([
      line(2026, 10, 1, 'VIR Salaire Test', 200000),
      line(2026, 10, 5, 'CARTE Carrefour Test', -50000),
      line(2026, 10, 6, 'VIR Livret Test', -10000),
      line(2026, 11, 1, 'VIR Salaire Test', 200000),
      line(2026, 11, 5, 'CARTE Carrefour Test', -70000),
    ]);

    expect(vRows.map((pRow) => pRow.month), [DateTime(2026, 10), DateTime(2026, 11)]);
    expect(vRows.first.spentCents, 50000);
    expect(vRows.first.leftCents, 150000);
    expect(vRows.last.leftCents, 130000);
  });

  group('prélèvement qui change de montant', () {
    test('un montant stable qui bouge est signalé', () {
      final vChanges = amountChanges([
        line(2026, 9, 5, 'PRLV SEPA Streaming Test', -1349),
        line(2026, 10, 5, 'PRLV SEPA Streaming Test', -1349),
        line(2026, 11, 5, 'PRLV SEPA Streaming Test', -1599),
      ]);

      expect(vChanges.single.beforeCents, 1349);
      expect(vChanges.single.nowCents, 1599);
      expect(vChanges.single.gapCents, 250);
    });

    test('des montants qui varient toujours, comme les courses, ne ressortent pas', () {
      expect(
        amountChanges([
          line(2026, 9, 5, 'CARTE Carrefour Test', -4120),
          line(2026, 10, 5, 'CARTE Carrefour Test', -5230),
          line(2026, 11, 5, 'CARTE Carrefour Test', -3890),
        ]),
        isEmpty,
      );
    });

    test('une petite variation ou deux mois seulement ne comptent pas', () {
      expect(
        amountChanges([
          line(2026, 9, 5, 'PRLV SEPA Streaming Test', -1349),
          line(2026, 10, 5, 'PRLV SEPA Streaming Test', -1349),
          line(2026, 11, 5, 'PRLV SEPA Streaming Test', -1359),
        ]),
        isEmpty,
      );
      expect(
        amountChanges([
          line(2026, 10, 5, 'PRLV SEPA Streaming Test', -1349),
          line(2026, 11, 5, 'PRLV SEPA Streaming Test', -1999),
        ]),
        isEmpty,
      );
    });
  });

  group('factures d\'une année sur l\'autre', () {
    test('les trois derniers mois sont comparés aux mêmes mois un an plus tôt', () {
      final vLines = [
        for (var vMonth = 9; vMonth <= 11; vMonth++) ...[
          line(2025, vMonth, 3, 'PRLV EDF Test', -8000),
          line(2026, vMonth, 3, 'PRLV EDF Test', -9000),
        ],
      ];

      final vYear = billsYearOverYear(vLines)!;

      expect(vYear.months, [DateTime(2026, 9), DateTime(2026, 10), DateTime(2026, 11)]);
      expect(vYear.thisYearCents, 27000);
      expect(vYear.lastYearCents, 24000);
      expect(vYear.gapCents, 3000);
    });

    test('sans relevé un an plus tôt, rien n\'est comparé', () {
      expect(billsYearOverYear([line(2026, 11, 3, 'PRLV EDF Test', -9000)]), isNull);
      expect(billsYearOverYear(const []), isNull);
    });
  });

  group('ce qui peut être mis de côté', () {
    test('on propose le plus petit de 20 % des entrées et de ce qui reste', () {
      final vProposal = proposeSavings([
        line(2026, 11, 1, 'VIR Salaire Test', 200000),
        line(2026, 11, 5, 'CARTE Carrefour Test', -170000),
      ])!;

      expect(vProposal.ruleCents, 40000);
      expect(vProposal.marginCents, 30000);
      expect(vProposal.suggestedCents, 30000);
      expect(vProposal.reserveLowCents, 400000);
      expect(vProposal.reserveHighCents, 1200000);
      expect(vProposal.monthsToLow, 14);
    });

    test('quand il reste beaucoup, la règle des 20 % plafonne', () {
      final vProposal = proposeSavings([
        line(2026, 11, 1, 'VIR Salaire Test', 200000),
        line(2026, 11, 5, 'CARTE Carrefour Test', -50000),
      ])!;

      expect(vProposal.suggestedCents, 40000);
    });

    test('quand on dépense plus qu\'on ne gagne, rien n\'est proposé', () {
      final vProposal = proposeSavings([
        line(2026, 11, 1, 'VIR Salaire Test', 100000),
        line(2026, 11, 5, 'CARTE Carrefour Test', -120000),
      ])!;

      expect(vProposal.marginCents, 0);
      expect(vProposal.suggestedCents, 0);
      expect(vProposal.monthsToLow, isNull);
    });

    test('sans entrée d\'argent ni ligne, pas de proposition', () {
      expect(proposeSavings(const []), isNull);
      expect(proposeSavings([line(2026, 11, 5, 'CARTE Carrefour Test', -1000)]), isNull);
    });
  });
}
