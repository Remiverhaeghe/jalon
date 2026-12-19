/// Papiers et réglages dans la synchronisation : sans date d'enregistrement par ligne, on ne peut
/// pas dire laquelle des deux versions est la plus récente. La fusion ne fait donc qu'ajouter ce
/// qui manque ici ; ce qui existe déjà des deux côtés garde la version locale, rien n'est écrasé
/// ni retiré.
library;

import '../storage/paper_store.dart';

/// Papiers fusionnés et nombre de lignes venues de l'autre côté.
class PapersMerge {
  const PapersMerge(this.data, this.added);

  final PaperData data;
  final int added;
}

(List<T>, int) _union<T>(List<T> pLocal, List<T> pRemote, String Function(T) pId) {
  final vIds = {for (final vItem in pLocal) pId(vItem)};
  final vNew = [
    for (final vItem in pRemote)
      if (vIds.add(pId(vItem))) vItem,
  ];

  return ([...pLocal, ...vNew], vNew.length);
}

/// Ajoute à [pLocal] les dossiers, règles, papiers, à-faire et pièces d'identité de [pRemote] qui
/// n'y sont pas (même identifiant).
PapersMerge mergePapers(PaperData pLocal, PaperData pRemote) {
  final (vFolders, vA) = _union(pLocal.folders, pRemote.folders, (v) => v.id);
  final (vRules, vB) = _union(pLocal.rules, pRemote.rules, (v) => v.id);
  final (vPapers, vC) = _union(pLocal.papers, pRemote.papers, (v) => v.id);
  final (vTodos, vD) = _union(pLocal.todos, pRemote.todos, (v) => v.id);
  final (vIdentities, vE) = _union(pLocal.identities, pRemote.identities, (v) => v.id);

  return PapersMerge(
    PaperData(
      folders: vFolders,
      rules: vRules,
      papers: vPapers,
      todos: vTodos,
      identities: vIdentities,
    ),
    vA + vB + vC + vD + vE,
  );
}

/// Réglages fusionnés et nombre de clés venues de l'autre côté.
class SettingsMerge {
  const SettingsMerge(this.data, this.added);

  final Map<String, Object?> data;
  final int added;
}

/// Ajoute à [pLocal] les réglages de [pRemote] dont la clé manque ici, hors [pSkip].
SettingsMerge mergeSettings(
  Map<String, Object?> pLocal,
  Map<String, Object?> pRemote, {
  Set<String> pSkip = const {},
}) {
  final rData = {...pLocal};
  var rAdded = 0;
  for (final vEntry in pRemote.entries) {
    if (!pSkip.contains(vEntry.key) && vEntry.value != null && rData[vEntry.key] == null) {
      rData[vEntry.key] = vEntry.value;
      rAdded++;
    }
  }

  return SettingsMerge(rData, rAdded);
}
