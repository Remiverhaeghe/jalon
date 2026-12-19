/// Papiers et réglages dans la synchronisation : sans date d'enregistrement par ligne, on ne peut
/// pas dire laquelle des deux versions est la plus récente. La fusion ajoute donc ce qui manque ici
/// et ne complète ce qui existe des deux côtés que dans un seul sens possible (une démarche plus
/// avancée, une photo prise, une règle arrêtée) ; le reste garde la version locale, rien n'est
/// écrasé ni retiré.
library;

import 'papers.dart';
import '../storage/paper_store.dart';

/// Papiers fusionnés et nombre de lignes venues de l'autre côté.
class PapersMerge {
  const PapersMerge(this.data, this.added, {this.updated = 0});

  final PaperData data;
  final int added;

  /// Démarches existant des deux côtés dont l'avancement a été complété par l'autre côté.
  final int updated;
}

/// Rang d'avancement d'une démarche : plus il est haut, plus elle est avancée.
int _stageRank(TodoStage pStage) => switch (pStage) {
  TodoStage.todo => 0,
  TodoStage.sent => 1,
  TodoStage.waiting => 2,
  TodoStage.incomplete => 3,
  TodoStage.accepted => 4,
  TodoStage.refused => 4,
};

/// Fusionne deux versions de la même démarche sans rien perdre : fait si l'une des deux l'est,
/// l'état le plus avancé (avec son jour d'envoi), et les notes des deux journaux, sans doublon,
/// de la plus ancienne à la plus récente. À égalité, la version locale l'emporte.
PaperTodo mergeTodo(PaperTodo pLocal, PaperTodo pRemote) {
  final vAhead = _stageRank(pRemote.stage) > _stageRank(pLocal.stage) ? pRemote : pLocal;
  final vKnown = {for (final vNote in pLocal.notes) '${vNote.on.toIso8601String()}|${vNote.text}'};
  final vNotes = [
    ...pLocal.notes,
    for (final vNote in pRemote.notes)
      if (!vKnown.contains('${vNote.on.toIso8601String()}|${vNote.text}')) vNote,
  ]..sort((pA, pB) => pA.on.compareTo(pB.on));

  return PaperTodo(
    id: pLocal.id,
    folderId: pLocal.folderId,
    kind: pLocal.kind,
    title: pLocal.title,
    due: pLocal.due ?? pRemote.due,
    done: pLocal.done || pRemote.done,
    stage: vAhead.stage,
    sentOn: vAhead.sentOn ?? pLocal.sentOn ?? pRemote.sentOn,
    notes: vNotes,
  );
}

bool _sameTodo(PaperTodo pA, PaperTodo pB) =>
    pA.done == pB.done &&
    pA.stage == pB.stage &&
    pA.sentOn == pB.sentOn &&
    pA.due == pB.due &&
    pA.notes.length == pB.notes.length;

(List<T>, int) _union<T>(List<T> pLocal, List<T> pRemote, String Function(T) pId) {
  final vIds = {for (final vItem in pLocal) pId(vItem)};
  final vNew = [
    for (final vItem in pRemote)
      if (vIds.add(pId(vItem))) vItem,
  ];

  return ([...pLocal, ...vNew], vNew.length);
}

/// Un papier présent des deux côtés : la photo prise d'un seul côté est gardée.
Paper mergePaper(Paper pLocal, Paper pRemote) => Paper(
  id: pLocal.id,
  folderId: pLocal.folderId,
  kind: pLocal.kind,
  period: pLocal.period,
  proof: pLocal.proof ?? pRemote.proof,
);

/// Une règle présente des deux côtés : une règle arrêtée d'un seul côté reste arrêtée, et le rythme
/// choisi d'un seul côté est gardé.
PaperRule mergeRule(PaperRule pLocal, PaperRule pRemote) => PaperRule(
  id: pLocal.id,
  folderId: pLocal.folderId,
  kind: pLocal.kind,
  from: pLocal.from,
  to: pLocal.to ?? pRemote.to,
  cadence: pLocal.cadence ?? pRemote.cadence,
);

/// Ajoute à [pLocal] les éléments de [pRemote] qui n'y sont pas et fusionne par [pMerge] ceux qui
/// existent des deux côtés ; renvoie la liste, le nombre d'ajoutés et le nombre de complétés.
(List<T>, int, int) _mergeById<T>(
  List<T> pLocal,
  List<T> pRemote,
  String Function(T) pId,
  T Function(T, T) pMerge,
  bool Function(T, T) pSame,
) {
  final vRemote = {for (final vItem in pRemote) pId(vItem): vItem};
  final vLocalIds = {for (final vItem in pLocal) pId(vItem)};
  var vUpdated = 0;
  final rList = <T>[];
  for (final vItem in pLocal) {
    final vOther = vRemote[pId(vItem)];
    if (vOther == null) {
      rList.add(vItem);
      continue;
    }
    final vMerged = pMerge(vItem, vOther);
    if (!pSame(vMerged, vItem)) {
      vUpdated++;
    }
    rList.add(vMerged);
  }
  final vNew = <T>[];
  for (final vItem in pRemote) {
    if (!vLocalIds.contains(pId(vItem)) && !vNew.any((v) => pId(v) == pId(vItem))) {
      vNew.add(vItem);
    }
  }

  return ([...rList, ...vNew], vNew.length, vUpdated);
}

/// Ajoute à [pLocal] les dossiers, règles, papiers, à-faire et pièces d'identité de [pRemote] qui
/// n'y sont pas (même identifiant). Ce qui existe des deux côtés est fusionné sans rien perdre :
/// [mergeTodo] pour une démarche, [mergePaper] pour la photo d'un papier, [mergeRule] pour la fin
/// d'une règle. Un dossier ou une pièce d'identité présent des deux côtés garde la version locale,
/// faute de date pour savoir laquelle est la plus récente.
PapersMerge mergePapers(PaperData pLocal, PaperData pRemote) {
  final (vFolders, vA) = _union(pLocal.folders, pRemote.folders, (v) => v.id);
  final (vRules, vB, vRuleUpdates) = _mergeById(
    pLocal.rules,
    pRemote.rules,
    (v) => v.id,
    mergeRule,
    (pA, pB) => pA.to == pB.to && pA.cadence == pB.cadence,
  );
  final (vPapers, vC, vPaperUpdates) = _mergeById(
    pLocal.papers,
    pRemote.papers,
    (v) => v.id,
    mergePaper,
    (pA, pB) => pA.proof == pB.proof,
  );
  final (vTodos, vD, vTodoUpdates) = _mergeById(
    pLocal.todos,
    pRemote.todos,
    (v) => v.id,
    mergeTodo,
    _sameTodo,
  );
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
    updated: vRuleUpdates + vPaperUpdates + vTodoUpdates,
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
