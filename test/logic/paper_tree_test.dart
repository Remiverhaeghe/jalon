import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/paper_tree.dart';
import 'package:jalon/logic/papers.dart';

Paper _paper(String pId, PaperKind pKind, DateTime pPeriod) =>
    Paper(id: pId, folderId: 'f', kind: pKind, period: pPeriod);

void main() {
  test('chaque sorte de papier a son sujet', () {
    expect(paperCategory(PaperKind.payslip), PaperCategory.work);
    expect(paperCategory(PaperKind.pensionStatement), PaperCategory.work);
    expect(paperCategory(PaperKind.bankStatement), PaperCategory.money);
    expect(paperCategory(PaperKind.lifeInsurance), PaperCategory.money);
    expect(paperCategory(PaperKind.investmentSheet), PaperCategory.money);
    expect(paperCategory(PaperKind.rentReceipt), PaperCategory.home);
    expect(paperCategory(PaperKind.insuranceCertificate), PaperCategory.home);
    expect(paperCategory(PaperKind.taxNotice), PaperCategory.tax);
    expect(paperCategory(PaperKind.identity), PaperCategory.identity);
    expect(paperCategory(PaperKind.other), PaperCategory.other);
    for (final vKind in PaperKind.values) {
      expect(PaperCategory.values, contains(paperCategory(vKind)));
    }
  });

  test('l\'arbre range par sujet, sorte puis année, le plus récent d\'abord', () {
    final vTree = buildPaperTree([
      _paper('a', PaperKind.payslip, DateTime(2025, 3)),
      _paper('b', PaperKind.payslip, DateTime(2026, 1)),
      _paper('c', PaperKind.payslip, DateTime(2026, 5)),
      _paper('d', PaperKind.taxNotice, DateTime(2026)),
      _paper('e', PaperKind.lifeInsurance, DateTime(2026)),
      _paper('f', PaperKind.investmentSheet, DateTime(2026)),
    ]);

    expect([for (final vOne in vTree) vOne.category], [
      PaperCategory.work,
      PaperCategory.money,
      PaperCategory.tax,
    ]);
    final vWork = vTree.first;
    expect(vWork.count, 3);
    expect([for (final vYear in vWork.kinds.single.years) vYear.year], [2026, 2025]);
    expect([for (final vOne in vWork.kinds.single.years.first.papers) vOne.id], ['c', 'b']);
    expect(vWork.kinds.single.count, 3);
    expect([for (final vKind in vTree[1].kinds) vKind.kind], [
      PaperKind.lifeInsurance,
      PaperKind.investmentSheet,
    ]);
  });

  test('un nom de fichier garde lettres et chiffres, rien de dangereux', () {
    expect(safeFileName('Maison - Quittance é 2026-04'), 'Maison - Quittance é 2026-04');
    expect(safeFileName('../a/b:c*?  d'), '..abc d');
    expect(safeFileName('  '), '');
  });

  test('sans papier, pas d\'arbre', () {
    expect(buildPaperTree(const []), isEmpty);
  });
}
