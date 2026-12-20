import 'item.dart';
import 'papers.dart';
import 'rental.dart';
import 'tax_receipts.dart';

/// Ce qu'une recherche peut trouver.
enum SearchKind { item, folder, paper, todo, expense, receipt }

/// Un résultat : de quoi l'afficher et de quoi ouvrir la bonne fiche.
class SearchHit {
  const SearchHit({
    required this.kind,
    required this.id,
    required this.title,
    this.folderId,
    this.excerpt,
  });

  final SearchKind kind;

  /// Identifiant de l'élément, du dossier, du papier, de l'à-faire, de la dépense ou du reçu.
  final String id;
  final String title;

  /// Dossier de rattachement, pour ouvrir le papier ou l'à-faire dans son dossier.
  final String? folderId;

  /// Passage du texte lu sur la photo d'un papier, quand c'est lui qui a été trouvé.
  final String? excerpt;
}

/// Nombre de caractères gardés de chaque côté du mot trouvé dans un extrait.
const excerptSide = 30;

/// Passage de [pText] autour de [pQuery] (sans tenir compte des majuscules), sur une seule ligne,
/// avec « … » quand il est coupé ; null quand [pQuery] n'y est pas.
String? textExcerpt(String pText, String pQuery) {
  final vText = pText.replaceAll(RegExp(r'\s+'), ' ').trim();
  final vQuery = pQuery.trim().toLowerCase();
  final vAt = vQuery.isEmpty ? -1 : vText.toLowerCase().indexOf(vQuery);
  if (vAt < 0) {
    return null;
  }
  final vFrom = vAt - excerptSide < 0 ? 0 : vAt - excerptSide;
  final vEnd = vAt + vQuery.length + excerptSide;
  final vTo = vEnd > vText.length ? vText.length : vEnd;
  final rExcerpt =
      '${vFrom > 0 ? '…' : ''}${vText.substring(vFrom, vTo).trim()}${vTo < vText.length ? '…' : ''}';

  return rExcerpt;
}

/// Longueur minimale d'une recherche : un seul caractère ramènerait presque tout.
const minSearchLength = 2;

/// Cherche [pQuery] dans les éléments (nom, note, groupe), les dossiers, les papiers (type, mois et
/// texte lu sur leur photo, donné par [pPaperTexts] selon l'identifiant du papier) et les à-faire,
/// sans tenir compte des majuscules. [pKindLabel] donne le libellé d'un type de papier, qui vit
/// dans les textes de l'appli. Les dépenses de logement (libellé, nature, logement, mois) et les
/// reçus fiscaux (organisme, nature, mois) se cherchent aussi quand ils sont donnés.
List<SearchHit> searchAll({
  required String pQuery,
  required List<JalonItem> pItems,
  required List<PaperFolder> pFolders,
  required List<Paper> pPapers,
  required List<PaperTodo> pTodos,
  required String Function(PaperKind) pKindLabel,
  Map<String, String> pPaperTexts = const {},
  List<RentalExpense> pExpenses = const [],
  Map<String, String> pUnitNames = const {},
  String Function(RentalExpenseKind)? pExpenseLabel,
  List<TaxReceipt> pReceipts = const [],
  String Function(ReceiptKind)? pReceiptLabel,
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
    final vExcerpt = textExcerpt(pPaperTexts[vPaper.id] ?? '', vQuery);
    if (has(vLabel) || has(vMonth) || has(vNames[vPaper.folderId] ?? '') || vExcerpt != null) {
      rHits.add(
        SearchHit(
          kind: SearchKind.paper,
          id: vPaper.id,
          title: '$vLabel $vMonth',
          folderId: vPaper.folderId,
          excerpt: vExcerpt,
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
  if (pExpenseLabel != null) {
    for (final vExpense in pExpenses) {
      final vLabel = pExpenseLabel(vExpense.kind);
      final vUnit = pUnitNames[vExpense.unitId] ?? '';
      final vMonth = _month(vExpense.paidOn);
      if (has(vExpense.label) || has(vLabel) || has(vUnit) || has(vMonth)) {
        rHits.add(
          SearchHit(
            kind: SearchKind.expense,
            id: vExpense.id,
            title: vExpense.label.isEmpty ? vLabel : vExpense.label,
            excerpt: '$vUnit · $vMonth',
          ),
        );
      }
    }
  }
  if (pReceiptLabel != null) {
    for (final vReceipt in pReceipts) {
      final vLabel = pReceiptLabel(vReceipt.kind);
      final vMonth = _month(vReceipt.date);
      if (has(vReceipt.label) || has(vLabel) || has(vMonth)) {
        rHits.add(
          SearchHit(
            kind: SearchKind.receipt,
            id: vReceipt.id,
            title: vReceipt.label.isEmpty ? vLabel : vReceipt.label,
            excerpt: '$vLabel · $vMonth',
          ),
        );
      }
    }
  }

  return rHits;
}

String _month(DateTime pDate) => '${pDate.year}-${pDate.month.toString().padLeft(2, '0')}';
