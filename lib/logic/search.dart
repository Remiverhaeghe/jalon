import 'item.dart';
import 'papers.dart';

/// Ce qu'une recherche peut trouver.
enum SearchKind { item, folder, paper, todo }

/// Un résultat : de quoi l'afficher et de quoi ouvrir la bonne fiche.
class SearchHit {
  const SearchHit({required this.kind, required this.id, required this.title, this.folderId});

  final SearchKind kind;

  /// Identifiant de l'élément, du dossier, du papier ou de l'à-faire trouvé.
  final String id;
  final String title;

  /// Dossier de rattachement, pour ouvrir le papier ou l'à-faire dans son dossier.
  final String? folderId;
}

/// Longueur minimale d'une recherche : un seul caractère ramènerait presque tout.
const minSearchLength = 2;

/// Cherche [pQuery] dans les éléments (nom, note, groupe), les dossiers, les papiers (type et mois)
/// et les à-faire, sans tenir compte des majuscules. [pKindLabel] donne le libellé d'un type de
/// papier, qui vit dans les textes de l'appli.
List<SearchHit> searchAll({
  required String pQuery,
  required List<JalonItem> pItems,
  required List<PaperFolder> pFolders,
  required List<Paper> pPapers,
  required List<PaperTodo> pTodos,
  required String Function(PaperKind) pKindLabel,
}) {
  final vQuery = pQuery.trim().toLowerCase();
  if (vQuery.length < minSearchLength) {
    return const [];
  }
  bool has(String pText) => pText.toLowerCase().contains(vQuery);
  final vNames = {for (final vFolder in pFolders) vFolder.id: vFolder.name};
  final rHits = <SearchHit>[];

  for (final vItem in pItems) {
    if (has(vItem.name) || has(vItem.note) || has(vItem.group)) {
      rHits.add(SearchHit(kind: SearchKind.item, id: vItem.id, title: vItem.name));
    }
  }
  for (final vFolder in pFolders) {
    if (has(vFolder.name)) {
      rHits.add(SearchHit(kind: SearchKind.folder, id: vFolder.id, title: vFolder.name));
    }
  }
  for (final vPaper in pPapers) {
    final vMonth = _month(vPaper.period);
    final vLabel = pKindLabel(vPaper.kind);
    if (has(vLabel) || has(vMonth) || has(vNames[vPaper.folderId] ?? '')) {
      rHits.add(
        SearchHit(
          kind: SearchKind.paper,
          id: vPaper.id,
          title: '$vLabel $vMonth',
          folderId: vPaper.folderId,
        ),
      );
    }
  }
  for (final vTodo in pTodos) {
    if (has(vTodo.title)) {
      rHits.add(
        SearchHit(
          kind: SearchKind.todo,
          id: vTodo.id,
          title: vTodo.title,
          folderId: vTodo.folderId,
        ),
      );
    }
  }

  return rHits;
}

String _month(DateTime pDate) => '${pDate.year}-${pDate.month.toString().padLeft(2, '0')}';
