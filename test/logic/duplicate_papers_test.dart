import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/duplicate_papers.dart';
import 'package:jalon/logic/papers.dart';

DigestedPaper _one(String pId, String pFolder, String pProof, String pDigest, int pBytes) =>
    DigestedPaper(
      Paper(
        id: pId,
        folderId: pFolder,
        kind: PaperKind.payslip,
        period: DateTime(2026, 1),
        proof: pProof,
      ),
      pDigest,
      pBytes,
    );

void main() {
  test('deux fichiers identiques d\'un même dossier forment un doublon', () {
    final vGroups = duplicateGroups([
      _one('a', 'f', 'a.pdf', 'x', 1000),
      _one('b', 'f', 'b.pdf', 'x', 1000),
      _one('c', 'f', 'c.pdf', 'y', 500),
    ]);

    expect(vGroups, hasLength(1));
    expect(vGroups.single.keep.paper.id, 'a');
    expect(vGroups.single.extras.map((pOne) => pOne.paper.id), ['b']);
    expect(vGroups.single.savedBytes, 1000);
  });

  test('un fichier partagé par deux papiers n\'est pas un doublon', () {
    expect(
      duplicateGroups([_one('a', 'f', 'a.pdf', 'x', 10), _one('b', 'f', 'a.pdf', 'x', 10)]),
      isEmpty,
    );
  });

  test('le même contenu chez deux personnes reste séparé, et sans fichier est ignoré', () {
    final vNoProof = DigestedPaper(
      Paper(id: 'n', folderId: 'f', kind: PaperKind.other, period: DateTime(2026, 1)),
      'x',
      0,
    );

    expect(
      duplicateGroups([
        _one('a', 'f', 'a.pdf', 'x', 10),
        _one('b', 'g', 'b.pdf', 'x', 10),
        vNoProof,
      ]),
      isEmpty,
    );
  });

  test('un fichier en trop gardé par deux papiers ne compte qu\'une fois', () {
    final vGroups = duplicateGroups([
      _one('a', 'f', 'a.pdf', 'x', 700),
      _one('b', 'f', 'b.pdf', 'x', 700),
      _one('c', 'f', 'b.pdf', 'x', 700),
    ]);

    expect(vGroups.single.extras, hasLength(2));
    expect(vGroups.single.savedBytes, 700);
  });
}
