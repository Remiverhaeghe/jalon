import '../storage/paper_store.dart';
import 'papers.dart';

/// Délai par défaut avant de relancer une démarche restée sans réponse.
const followUpAfterDays = 15;

/// Une démarche partie et pas encore close, avec son dossier et le temps écoulé.
class PendingTodo {
  const PendingTodo({required this.todo, required this.folder, required this.days});

  final PaperTodo todo;
  final PaperFolder folder;

  /// Jours depuis l'envoi.
  final int days;

  /// Vrai quand la relance est due.
  bool isDue(int pAfterDays) => days >= pAfterDays;
}

/// Démarches envoyées, en attente de retour ou à compléter, les plus anciennes d'abord. Celles
/// déjà cochées « faites » ou dont le dossier n'existe plus sont écartées.
List<PendingTodo> pendingTodos(PaperData pData, DateTime pNow) {
  final rPending = <PendingTodo>[];
  for (final vTodo in pData.todos) {
    final vDays = vTodo.daysSinceSent(pNow);
    if (vTodo.done || vDays == null || !openStages.contains(vTodo.stage)) {
      continue;
    }
    for (final vFolder in pData.folders) {
      if (vFolder.id == vTodo.folderId) {
        rPending.add(PendingTodo(todo: vTodo, folder: vFolder, days: vDays));
      }
    }
  }
  rPending.sort((pA, pB) => pB.days.compareTo(pA.days));

  return rPending;
}
