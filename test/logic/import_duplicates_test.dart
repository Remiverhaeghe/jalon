import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/import_duplicates.dart';
import 'package:jalon/logic/papers.dart';

Paper _paper(
  String pId, {
  PaperKind pKind = PaperKind.payslip,
  int pMonth = 11,
  String pFolder = 'f',
  String? pAccount,
}) => Paper(
  id: pId,
  folderId: pFolder,
  kind: pKind,
  period: DateTime(2026, pMonth),
  account: pAccount,
);

void main() {
  test('un papier déjà rangé dans le même dossier est un doublon', () {
    final vDuplicates = duplicateIndexes([_paper('n'), _paper('m', pMonth: 12)], [_paper('a')]);

    expect(vDuplicates, {0});
  });

  test('un autre dossier ou une autre sorte ne sont pas des doublons', () {
    expect(duplicateIndexes([_paper('n', pFolder: 'g')], [_paper('a')]), isEmpty);
    expect(duplicateIndexes([_paper('n', pKind: PaperKind.bankStatement)], [_paper('a')]), isEmpty);
  });

  test('deux fois le même papier dans le lot : seul le second est décoché', () {
    expect(duplicateIndexes([_paper('a'), _paper('b'), _paper('c')], []), {1, 2});
  });

  test('les papiers « autre » ne se comparent pas, ni ceux sans dossier', () {
    expect(
      duplicateIndexes(
        [_paper('a', pKind: PaperKind.other), _paper('b', pKind: PaperKind.other), null],
        [_paper('c', pKind: PaperKind.other)],
      ),
      isEmpty,
    );
  });

  test('deux relevés de comptes différents le même mois : pas de doublon', () {
    final vOne = _paper('a', pKind: PaperKind.bankStatement, pAccount: '1');
    final vTwo = _paper('b', pKind: PaperKind.bankStatement, pAccount: '2');

    expect(duplicateIndexes([vTwo], [vOne]), isEmpty);
    expect(duplicateIndexes([_paper('c', pKind: PaperKind.bankStatement, pAccount: '1')], [vOne]), {
      0,
    });
  });
}
