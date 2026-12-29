import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/paper_tree.dart';
import 'package:jalon/logic/papers.dart';

Paper _paper(String pId, PaperKind pKind, DateTime pPeriod) =>
    Paper(id: pId, folderId: 'f', kind: pKind, period: pPeriod);

void main() {
  test('chaque sorte de papier a sa catégorie', () {
    expect(paperCategory(PaperKind.payslip), PaperCategory.income);
    expect(paperCategory(PaperKind.taxNotice), PaperCategory.tax);
    expect(paperCategory(PaperKind.bankStatement), PaperCategory.bank);
    expect(paperCategory(PaperKind.rentReceipt), PaperCategory.home);
    expect(paperCategory(PaperKind.insuranceCertificate), PaperCategory.home);
    expect(paperCategory(PaperKind.investmentSheet), PaperCategory.savings);
    expect(paperCategory(PaperKind.lifeInsurance), PaperCategory.savings);
    expect(paperCategory(PaperKind.pensionStatement), PaperCategory.retirement);
    expect(paperCategory(PaperKind.identity), PaperCategory.identity);
    expect(paperCategory(PaperKind.other), PaperCategory.other);
    for (final vKind in PaperKind.values) {
      expect(PaperCategory.values, contains(paperCategory(vKind)));
    }
  });

  test('l\'arbre range par catégorie, sorte puis année, le plus récent d\'abord', () {
    final vTree = buildPaperTree([
      _paper('a', PaperKind.payslip, DateTime(2025, 3)),
      _paper('b', PaperKind.payslip, DateTime(2026, 1)),
      _paper('c', PaperKind.payslip, DateTime(2026, 5)),
      _paper('d', PaperKind.taxNotice, DateTime(2026)),
      _paper('e', PaperKind.lifeInsurance, DateTime(2026)),
      _paper('f', PaperKind.investmentSheet, DateTime(2026)),
    ]);

    expect([for (final vOne in vTree) vOne.category], [
      PaperCategory.income,
      PaperCategory.tax,
      PaperCategory.savings,
    ]);
    final vIncome = vTree.first;
    expect(vIncome.count, 3);
    expect([for (final vYear in vIncome.kinds.single.years) vYear.year], [2026, 2025]);
    expect([for (final vOne in vIncome.kinds.single.years.first.papers) vOne.id], ['c', 'b']);
    expect(vIncome.kinds.single.count, 3);
    expect([for (final vKind in vTree.last.kinds) vKind.kind], [
      PaperKind.lifeInsurance,
      PaperKind.investmentSheet,
    ]);
  });

  test('sans papier, pas d\'arbre', () {
    expect(buildPaperTree(const []), isEmpty);
  });
}
