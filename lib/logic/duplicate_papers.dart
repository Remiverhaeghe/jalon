/// Doublons : deux papiers d'un même dossier qui gardent des fichiers identiques (le même scan
/// importé deux fois). On garde le plus ancien fichier, les autres papiers le reprennent et leur
/// fichier en trop est effacé ; aucun papier n'est supprimé.
library;

import 'papers.dart';

/// Un papier et l'empreinte du contenu de son fichier.
class DigestedPaper {
  const DigestedPaper(this.paper, this.digest, this.bytes);

  final Paper paper;
  final String digest;
  final int bytes;
}

/// Un fichier gardé et les papiers qui pointent vers un autre fichier identique.
class DuplicateGroup {
  const DuplicateGroup(this.keep, this.extras);

  final DigestedPaper keep;
  final List<DigestedPaper> extras;

  /// Octets rendus une fois les fichiers en trop effacés (un fichier compte une fois même si deux
  /// papiers le gardent).
  int get savedBytes {
    final vSeen = <String>{};
    var rBytes = 0;
    for (final vExtra in extras) {
      if (vSeen.add(vExtra.paper.proof ?? '')) {
        rBytes += vExtra.bytes;
      }
    }

    return rBytes;
  }
}

/// Les groupes de doublons de [pPapers] : même dossier, même empreinte, fichiers de noms différents.
/// Dans chaque groupe, le premier de la liste est gardé.
List<DuplicateGroup> duplicateGroups(List<DigestedPaper> pPapers) {
  final vByKey = <String, List<DigestedPaper>>{};
  for (final vOne in pPapers) {
    if (vOne.paper.proof == null) {
      continue;
    }
    vByKey.putIfAbsent('${vOne.paper.folderId}|${vOne.digest}', () => []).add(vOne);
  }
  final rGroups = <DuplicateGroup>[];
  for (final vList in vByKey.values) {
    final vKeep = vList.first;
    final vExtras = [
      for (final vOne in vList.skip(1))
        if (vOne.paper.proof != vKeep.paper.proof) vOne,
    ];
    if (vExtras.isNotEmpty) {
      rGroups.add(DuplicateGroup(vKeep, vExtras));
    }
  }

  return rGroups;
}
