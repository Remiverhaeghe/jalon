import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';

void main() {
  final vNow = DateTime(2026, 12, 6);

  test('les papiers attendus se comptent mois par mois, les présents s\'en déduisent', () {
    final vRules = [
      PaperRule(id: 'r', folderId: 'f', kind: PaperKind.payslip, from: DateTime(2026, 9)),
    ];
    final vPapers = [
      Paper(id: 'p', folderId: 'f', kind: PaperKind.payslip, period: DateTime(2026, 9)),
    ];

    expect(paperCoverage(vRules, vPapers, vNow), (have: 1, expected: 3));
  });

  test('un papier annuel et un papier unique comptent chacun leurs échéances', () {
    final vRules = [
      PaperRule(id: 'a', folderId: 'f', kind: PaperKind.taxNotice, from: DateTime(2024)),
      PaperRule(id: 'b', folderId: 'f', kind: PaperKind.identity, from: DateTime(2026)),
    ];

    expect(paperCoverage(vRules, const [], vNow), (have: 0, expected: 3));
  });

  test('sans règle, rien n\'est attendu', () {
    expect(paperCoverage(const [], const [], vNow), (have: 0, expected: 0));
  });
}
