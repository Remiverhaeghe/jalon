import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/tenant_file.dart';

Paper _paper(String pId, PaperKind pKind, DateTime pPeriod) =>
    Paper(id: pId, folderId: 'f', kind: pKind, period: pPeriod);

void main() {
  final vNow = DateTime(2026, 12, 6);

  TenantPieceStatus find(List<TenantPieceStatus> pList, TenantPiece pPiece) =>
      pList.firstWhere((pOne) => pOne.piece == pPiece);

  test('les trois derniers mois de fiches de paie et les autres pièces se comptent', () {
    final vList = tenantFile([
      _paper('a', PaperKind.payslip, DateTime(2026, 11)),
      _paper('b', PaperKind.payslip, DateTime(2026, 10)),
      _paper('c', PaperKind.payslip, DateTime(2026, 8)),
      _paper('d', PaperKind.taxNotice, DateTime(2025)),
      _paper('e', PaperKind.identity, DateTime(2020)),
    ], vNow);

    expect(find(vList, TenantPiece.payslips).have, 2);
    expect(find(vList, TenantPiece.payslips).complete, isFalse);
    expect(find(vList, TenantPiece.taxNotice).complete, isTrue);
    expect(find(vList, TenantPiece.identity).complete, isTrue);
    expect(find(vList, TenantPiece.insurance).have, 0);
    expect(find(vList, TenantPiece.rentReceipts).complete, isFalse);
  });

  test('une ancienne version remplacée ne compte pas', () {
    final vList = tenantFile([
      _paper('e', PaperKind.identity, DateTime(2020)).withArchived(pArchived: true),
    ], vNow);

    expect(find(vList, TenantPiece.identity).have, 0);
  });
}
