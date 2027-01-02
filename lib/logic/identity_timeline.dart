/// La frise des pièces d'identité de tout le foyer : ce qui est expiré ou expire dans l'année.
library;

import 'due.dart';
import 'identity_documents.dart';
import 'papers.dart';

/// Une pièce de la frise : le dossier (la personne) et les jours qui restent (négatif : expirée).
class IdentityEntry {
  const IdentityEntry({
    required this.document,
    required this.folder,
    required this.days,
    required this.state,
  });

  final IdentityDocument document;
  final PaperFolder folder;
  final int days;
  final IdentityState state;
}

/// Les pièces expirées ou qui expirent dans les [pHorizonDays] jours, de la plus pressée à la
/// moins pressée. Une pièce sans fin de validité, ou d'un dossier disparu, n'y figure pas.
List<IdentityEntry> identityTimeline(
  List<IdentityDocument> pDocuments,
  List<PaperFolder> pFolders,
  DateTime pNow, {
  int pHorizonDays = 365,
  Set<String>? pFolderIds,
}) {
  final vFolders = {for (final vFolder in pFolders) vFolder.id: vFolder};
  final rEntries = <IdentityEntry>[];
  for (final vDocument in pDocuments) {
    final vFolder = vFolders[vDocument.folderId];
    final vExpires = vDocument.expires;
    if (vFolder == null ||
        vExpires == null ||
        (pFolderIds != null && !pFolderIds.contains(vFolder.id))) {
      continue;
    }
    final vDays = daysUntil(vExpires, pNow);
    if (vDays > pHorizonDays) {
      continue;
    }
    rEntries.add(
      IdentityEntry(
        document: vDocument,
        folder: vFolder,
        days: vDays,
        state: identityState(vDocument, pNow),
      ),
    );
  }
  rEntries.sort((pA, pB) => pA.days.compareTo(pB.days));

  return rEntries;
}
