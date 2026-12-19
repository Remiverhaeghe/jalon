/// Papiers et réglages dans la synchronisation : sans date d'enregistrement par ligne, on ne peut
/// pas dire laquelle des deux versions est la plus récente. La fusion ajoute donc ce qui manque ici
/// et ne complète ce qui existe des deux côtés que dans un seul sens possible (une démarche plus
/// avancée, une photo prise, une règle arrêtée), et garde la version la plus récente d'un dossier ou
/// d'une pièce d'identité d'après sa date de modification ; sans date, la version locale reste,
/// rien n'est retiré.
library;

import 'identity_documents.dart';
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

/// Vrai quand la version distante, datée, est plus récente que la locale (ou que la locale, jamais
/// modifiée depuis que les dates existent, n'en a pas).
bool _remoteIsNewer(DateTime? pLocal, DateTime? pRemote) =>
    pRemote != null && (pLocal == null || pRemote.isAfter(pLocal));

/// Un dossier présent des deux côtés : la version modifiée en dernier l'emporte, la locale à défaut
/// de date.
PaperFolder mergeFolder(PaperFolder pLocal, PaperFolder pRemote) =>
    _remoteIsNewer(pLocal.updatedAt, pRemote.updatedAt) ? pRemote : pLocal;

/// Une pièce d'identité présente des deux côtés : la version modifiée en dernier l'emporte, la
/// locale à défaut de date.
IdentityDocument mergeIdentity(IdentityDocument pLocal, IdentityDocument pRemote) =>
    _remoteIsNewer(pLocal.updatedAt, pRemote.updatedAt) ? pRemote : pLocal;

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
/// d'une règle. Un dossier ou une pièce d'identité présent des deux côtés garde la version modifiée
/// en dernier ([mergeFolder], [mergeIdentity]) ; sans date, la version locale.
PapersMerge mergePapers(PaperData pLocal, PaperData pRemote) {
  final (vFolders, vA, vFolderUpdates) = _mergeById(
    pLocal.folders,
    pRemote.folders,
    (v) => v.id,
    mergeFolder,
    (pA, pB) => identical(pA, pB),
  );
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
  final (vIdentities, vE, vIdentityUpdates) = _mergeById(
    pLocal.identities,
    pRemote.identities,
    (v) => v.id,
    mergeIdentity,
    (pA, pB) => identical(pA, pB),
  );

  return PapersMerge(
    PaperData(
      folders: vFolders,
      rules: vRules,
      papers: vPapers,
      todos: vTodos,
      identities: vIdentities,
    ),
    vA + vB + vC + vD + vE,
    updated: vFolderUpdates + vRuleUpdates + vPaperUpdates + vTodoUpdates + vIdentityUpdates,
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
