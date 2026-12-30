import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/energy_cheque.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/payslips.dart';
import 'package:jalon/logic/year_summary.dart';

Paper _paper(String pId, PaperKind pKind, int pYear) =>
    Paper(id: pId, folderId: 'f', kind: pKind, period: DateTime(pYear, 6));

void main() {
  test('le résumé ne compte que l\'année demandée', () {
    final vSummary = summarizeYear(
      pYear: 2026,
      pPapers: [
        _paper('a', PaperKind.energyBill, 2026),
        _paper('b', PaperKind.phoneBill, 2026),
        _paper('c', PaperKind.energyCheque, 2026),
        _paper('d', PaperKind.energyBill, 2025),
      ],
      pPayslips: [
        PayslipFacts(period: DateTime(2026, 1), netCents: 200000),
        PayslipFacts(period: DateTime(2026, 2), netCents: 210000),
        PayslipFacts(period: DateTime(2025, 12), netCents: 190000),
        PayslipFacts(period: DateTime(2026, 3)),
      ],
      pBook: const ChequeBook().withAmount('c', 15000).withCheck('a', false).withCheck('b', true),
    );

    expect(vSummary.paperCount, 3);
    expect(vSummary.payslipCount, 3);
    expect(vSummary.netCents, 410000);
    expect(vSummary.chequeCents, 15000);
    expect(vSummary.billCount, 2);
    expect(vSummary.billsToCheck, 1);
  });

  test('une année vide donne des zéros', () {
    final vSummary = summarizeYear(
      pYear: 2024,
      pPapers: const [],
      pPayslips: const [],
      pBook: const ChequeBook(),
    );

    expect(vSummary.paperCount + vSummary.netCents + vSummary.chequeCents, 0);
  });
}
