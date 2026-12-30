import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/income_proofs.dart';
import 'package:jalon/logic/papers.dart';

Paper _paper(
  String pId,
  PaperKind pKind,
  int pYear,
  int pMonth, {
  String? proof = 'f',
  bool archived = false,
}) => Paper(
  id: pId,
  folderId: 'd',
  kind: pKind,
  period: DateTime(pYear, pMonth),
  proof: proof,
  archived: archived,
);

void main() {
  final vNow = DateTime(2026, 12, 15);

  test(
    'contrat, dernier avis, puis les trois derniers bulletins du plus ancien au plus récent',
    () {
      final vPapers = incomeProofPapers([
        _paper('s1', PaperKind.payslip, 2026, 8),
        _paper('s2', PaperKind.payslip, 2026, 9),
        _paper('s3', PaperKind.payslip, 2026, 10),
        _paper('s4', PaperKind.payslip, 2026, 11),
        _paper('s5', PaperKind.payslip, 2027, 1),
        _paper('n1', PaperKind.taxNotice, 2024, 1),
        _paper('n2', PaperKind.taxNotice, 2025, 1),
        _paper('c1', PaperKind.employmentContract, 2020, 3),
        _paper('c2', PaperKind.employmentContract, 2022, 3),
      ], vNow);

      expect(vPapers.map((pOne) => pOne.id), ['c2', 'n2', 's2', 's3', 's4']);
    },
  );

  test('sans fichier ou remplacé : écarté ; peu de bulletins : tous repris', () {
    final vPapers = incomeProofPapers([
      _paper('s1', PaperKind.payslip, 2026, 10),
      _paper('s2', PaperKind.payslip, 2026, 11, proof: null),
      _paper('s3', PaperKind.payslip, 2026, 9, archived: true),
      _paper('r', PaperKind.rentReceipt, 2026, 11),
    ], vNow);

    expect(vPapers.map((pOne) => pOne.id), ['s1']);
  });

  test('rien de gardé : liste vide', () {
    expect(incomeProofPapers(const [], vNow), isEmpty);
  });
}
