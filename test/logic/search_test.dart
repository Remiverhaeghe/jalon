import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/search.dart';

void main() {
  const vItems = [
    JalonItem(id: '1', family: DueFamily.upkeep, name: 'Chaudière', note: 'contrat Dupond'),
    JalonItem(id: '2', family: DueFamily.subscription, name: 'Fibre', group: 'Maison'),
  ];
  const vFolders = [PaperFolder(id: 'f1', name: 'Camille')];
  final vPapers = [
    Paper(id: 'p1', folderId: 'f1', kind: PaperKind.payslip, period: DateTime(2026, 3)),
  ];
  const vTodos = [
    PaperTodo(id: 't1', folderId: 'f1', kind: TodoKind.other, title: 'Renouveler la carte'),
  ];

  List<SearchHit> find(String pQuery) => searchAll(
    pQuery: pQuery,
    pItems: vItems,
    pFolders: vFolders,
    pPapers: vPapers,
    pTodos: vTodos,
    pKindLabel: (pKind) => pKind == PaperKind.payslip ? 'Fiche de paie' : 'Autre',
  );

  test('un caractère seul ne cherche rien', () {
    expect(find('c'), isEmpty);
    expect(find('  '), isEmpty);
  });

  test('trouve dans le nom, la note et le groupe, sans tenir compte des majuscules', () {
    expect(find('CHAUD').single.id, '1');
    expect(find('dupond').single.kind, SearchKind.item);
    expect(find('maison').single.id, '2');
  });

  test('trouve un dossier, un papier par son type ou son mois, et un à-faire', () {
    final vKinds = find('camille').map((pHit) => pHit.kind).toSet();
    expect(vKinds, {SearchKind.folder, SearchKind.paper});
    expect(find('paie').single.title, 'Fiche de paie 2026-03');
    expect(find('2026-03').single.folderId, 'f1');
    expect(find('carte').single.kind, SearchKind.todo);
  });

  test('rien de trouvé donne une liste vide', () {
    expect(find('zzz'), isEmpty);
  });

  test('trouve un papier par le texte lu sur sa photo, avec l\'extrait', () {
    final vHits = searchAll(
      pQuery: 'SALAIRE',
      pItems: vItems,
      pFolders: vFolders,
      pPapers: vPapers,
      pTodos: vTodos,
      pKindLabel: (pKind) => 'Fiche de paie',
      pPaperTexts: {'p1': 'Bulletin de mars\nSalaire de base 1 800,00'},
    );

    expect(vHits.single.id, 'p1');
    expect(vHits.single.excerpt, 'Bulletin de mars Salaire de base 1 800,00');
    expect(find('paie').single.excerpt, isNull);
  });

  group('textExcerpt', () {
    test('coupe autour du mot trouvé, avec des points de suspension', () {
      final vText = '${'a' * 50} Net à payer ${'b' * 50}';

      final vExcerpt = textExcerpt(vText, 'net à');

      expect(vExcerpt, startsWith('…'));
      expect(vExcerpt, endsWith('…'));
      expect(vExcerpt, contains('Net à payer'));
      expect(vExcerpt!.length, lessThanOrEqualTo(2 * excerptSide + 'net à'.length + 2));
    });

    test('garde le début et la fin quand le texte est court', () {
      expect(textExcerpt('  Avis\td\'impôt  2026 ', 'IMPÔT'), 'Avis d\'impôt 2026');
    });

    test('rend null quand le mot n\'y est pas ou que la recherche est vide', () {
      expect(textExcerpt('Quittance de loyer', 'facture'), isNull);
      expect(textExcerpt('Quittance de loyer', '  '), isNull);
    });
  });
}
