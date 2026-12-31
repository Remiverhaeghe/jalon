import '../logic/storage_usage.dart';
import 'papers_controller.dart';

/// La place prise par chaque papier qui a un fichier ; un fichier partagé par deux papiers (papier
/// à deux noms) ne compte qu'une fois.
Future<List<StorageEntry>> loadStorageEntries(PapersController pPapers) async {
  final vProofs = pPapers.proofs;
  final rEntries = <StorageEntry>[];
  if (vProofs == null) {
    return rEntries;
  }
  final vSeen = <String>{};
  for (final vPaper in pPapers.data.papers) {
    final vName = vPaper.proof;
    if (vName == null || !vSeen.add(vName)) {
      continue;
    }
    final vBytes = await vProofs.sizeOf(vName);
    if (vBytes != null) {
      rEntries.add(StorageEntry(vPaper, vBytes));
    }
  }

  return rEntries;
}
