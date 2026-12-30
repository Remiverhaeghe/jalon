import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/payslip_proofs.dart';

Paper _paper(
  String pId,
  int pYear,
  int pMonth, {
  PaperKind kind = PaperKind.payslip,
  String? proof = 'f',
  bool archived = false,
}) => Paper(
  id: pId,
  folderId: 'd',
  kind: kind,
  period: DateTime(pYear, pMonth),
  proof: proof,
  archived: archived,
);

void main() {
  test('les bulletins de l\'année avec fichier, du plus ancien au plus récent', () {
    final vPapers = payslipProofsOfYear([
      _paper('c', 2026, 3),
      _paper('a', 2026, 1),
      _paper('x', 2025, 12),
      _paper('r', 2026, 2, kind: PaperKind.rentReceipt),
      _paper('n', 2026, 4, proof: null),
      _paper('o', 2026, 5, archived: true),
      _paper('b', 2026, 2),
    ], 2026);

    expect(vPapers.map((pOne) => pOne.id), ['a', 'b', 'c']);
  });

  test('aucun bulletin : liste vide', () {
    expect(payslipProofsOfYear(const [], 2026), isEmpty);
  });
}
