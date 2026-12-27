import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_categories.dart';
import 'package:jalon/logic/tax_receipts.dart';
import 'package:jalon/logic/year_documents.dart';

StatementLine _line(int pMonth, int pDay, String pLabel, int pCents, {int pYear = 2026}) =>
    StatementLine(date: DateTime(pYear, pMonth, pDay), label: pLabel, cents: pCents);

List<StatementLine> _year() => [
  for (var vMonth = 1; vMonth <= 12; vMonth++) ...[
    _line(vMonth, 1, 'VIR Salaire Test SA', 200000),
    _line(vMonth, 3, 'PRLV Loyer Test', -60000),
    _line(vMonth, 10, 'CARTE Carrefour Test', -30000),
    _line(vMonth, 15, 'VIR Livret A Test', -10000),
  ],
];

void main() {
  group('yearReport', () {
    test('cumule entrées, sorties et épargne de l\'année, familles de la plus lourde', () {
      final vReport = yearReport(_year(), 2026)!;

      expect(vReport.months, 12);
      expect(vReport.incomeCents, 2400000);
      expect(vReport.spentCents, 1080000);
      expect(vReport.leftCents, 1320000);
      expect(vReport.savedCents, 120000);
      expect(vReport.families.first.$1, StatementCategory.housing);
      expect(vReport.families.first.$2, 720000);
      expect(vReport.families.map((pOne) => pOne.$1), isNot(contains(StatementCategory.savings)));
      expect(vReport.recurringCount, greaterThan(0));
      expect(vReport.recurringYearlyCents, greaterThan(0));
    });

    test('null sans ligne dans l\'année', () {
      expect(yearReport(_year(), 2024), isNull);
      expect(yearReport(const [], 2026), isNull);
    });

    test('limite le classement au nombre demandé', () {
      expect(yearReport(_year(), 2026, pTop: 1)!.families, hasLength(1));
    });
  });

  group('loanFile', () {
    test('moyennes mensuelles sur les derniers mois, charges fixes en part des revenus', () {
      final vFile = loanFile(_year())!;

      expect(vFile.months, 6);
      expect(vFile.incomeCents, 200000);
      expect(vFile.spentCents, 90000);
      expect(vFile.savedCents, 10000);
      expect(vFile.fixedCents, greaterThan(0));
      expect(vFile.fixedPercent, isNotNull);
    });

    test('null sans mois, et pas de part sans revenu', () {
      expect(loanFile(const []), isNull);
      final vNoIncome = loanFile([_line(12, 3, 'CARTE Carrefour Test', -3000)])!;

      expect(vNoIncome.fixedPercent, isNull);
    });
  });

  group('taxCandidates', () {
    final vLines = [
      _line(3, 4, 'PRLV Croix Rouge Don', -5000),
      _line(4, 4, 'CESU Test', -12000),
      _line(5, 4, 'PRLV Creche Test', -40000),
      _line(6, 4, 'CARTE Carrefour Test', -9000),
      _line(7, 4, 'PRLV Croix Rouge Don', -5000, pYear: 2025),
      _line(8, 4, 'VIR Don recu', 5000),
    ];

    test('repère dons, emploi à domicile et garde de l\'année, dans l\'ordre des dates', () {
      final vFound = taxCandidates(vLines, 2026);

      expect(vFound.map((pOne) => pOne.kind), [
        ReceiptKind.donation,
        ReceiptKind.homeHelp,
        ReceiptKind.childcare,
      ]);
      expect(taxTotalCents(vFound, ReceiptKind.donation), 5000);
      expect(taxTotalCents(vFound, ReceiptKind.childcare), 40000);
    });

    test('rien pour une autre année ni pour les entrées d\'argent', () {
      expect(taxCandidates(vLines, 2024), isEmpty);
      expect(taxCandidates([_line(8, 4, 'VIR Don recu', 5000)], 2026), isEmpty);
    });
  });
}
