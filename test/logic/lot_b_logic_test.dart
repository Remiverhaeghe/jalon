import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/borrowing.dart';
import 'package:jalon/logic/income_tax.dart';
import 'package:jalon/logic/loan_file.dart';
import 'package:jalon/logic/loans.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/payslip_tax_check.dart';
import 'package:jalon/logic/payslips.dart';
import 'package:jalon/logic/tax_history.dart';

Paper _paper(PaperKind pKind, DateTime pPeriod, {bool pArchived = false}) => Paper(
  id: '${pKind.name}${pPeriod.toIso8601String()}',
  folderId: 'f',
  kind: pKind,
  period: pPeriod,
  archived: pArchived,
);

void main() {
  test('un versement sur un PER fait économiser l\'impôt de la tranche, dans le plafond', () {
    final vSaved = perSavingCents(5000000, 1, 200000, pCouple: false);

    expect(vSaved, closeTo(200000 * 30 ~/ 100, 1));
    expect(perSavingCents(5000000, 1, 0, pCouple: false), 0);
    expect(perSavingCents(0, 1, 100, pCouple: false), 0);
    expect(
      perSavingCents(5000000, 1, 9000000, pCouple: false),
      perSavingCents(5000000, 1, 500000, pCouple: false),
    );
  });

  PayslipFacts slip(int pMonth, int pNet, {int pYear = 2025}) =>
      PayslipFacts(period: DateTime(pYear, pMonth), netCents: pNet);

  test('le revenu de l\'avis autour de 90 % du net payé est cohérent, un grand écart non', () {
    final vSlips = [for (var vMonth = 1; vMonth <= 12; vMonth++) slip(vMonth, 200000)];
    const vTotal = 2400000;

    expect(
      payslipTaxCheck(const TaxNotice(year: 2025, incomeCents: 2160000, taxCents: 0), vSlips).state,
      PayslipTaxState.ok,
    );
    final vGap = payslipTaxCheck(
      const TaxNotice(year: 2025, incomeCents: 1200000, taxCents: 0),
      vSlips,
    );
    expect(vGap.state, PayslipTaxState.gap);
    expect(vGap.percent, 50);
    expect(vGap.paidCents, vTotal);
  });

  test('trop peu de bulletins ou une autre année : on ne sait pas', () {
    final vFew = [for (var vMonth = 1; vMonth <= 6; vMonth++) slip(vMonth, 200000)];

    expect(
      payslipTaxCheck(const TaxNotice(year: 2025, incomeCents: 100, taxCents: 0), vFew).state,
      PayslipTaxState.unknown,
    );
    final vOther = [for (var vMonth = 1; vMonth <= 12; vMonth++) slip(vMonth, 200000, pYear: 2024)];
    expect(
      payslipTaxCheck(const TaxNotice(year: 2025, incomeCents: 2000000, taxCents: 0), vOther).state,
      PayslipTaxState.unknown,
    );
  });

  test('le dossier de prêt compte les mois, les années et les pièces non archivées', () {
    final vNow = DateTime(2026, 12, 28);
    final vStatus = loanFile([
      _paper(PaperKind.identity, DateTime(2026, 1)),
      _paper(PaperKind.payslip, DateTime(2026, 11)),
      _paper(PaperKind.payslip, DateTime(2026, 10)),
      _paper(PaperKind.payslip, DateTime(2026, 9)),
      _paper(PaperKind.taxNotice, DateTime(2026, 1)),
      _paper(PaperKind.taxNotice, DateTime(2025, 1)),
      _paper(PaperKind.bankStatement, DateTime(2026, 11)),
      _paper(PaperKind.energyBill, DateTime(2026, 11)),
      _paper(PaperKind.phoneBill, DateTime(2026, 5)),
      _paper(PaperKind.identity, DateTime(2026, 2), pArchived: true),
    ], vNow);
    final vByPiece = {for (final vOne in vStatus) vOne.piece: vOne};

    expect(vByPiece[LoanPiece.identity]!.have, 1);
    expect(vByPiece[LoanPiece.payslips]!.complete, isTrue);
    expect(vByPiece[LoanPiece.taxNotices]!.complete, isTrue);
    expect(vByPiece[LoanPiece.statements]!.have, 1);
    expect(vByPiece[LoanPiece.statements]!.complete, isFalse);
    expect(vByPiece[LoanPiece.proofOfAddress]!.complete, isTrue);
  });

  test('la capacité d\'emprunt suit la règle des 35 % moins les crédits en cours', () {
    expect(borrowingPayment(400000, 40000), 100000);
    expect(borrowingPayment(100000, 90000), 0);
    expect(borrowingCapital(100000, 0, 240), 24000000);
    expect(borrowingCapital(0, 300, 240), 0);
    final vCapital = borrowingCapital(100000, 350, 240);

    expect(paymentFor(vCapital, 350, 240), closeTo(100000, 2));
  });
}
