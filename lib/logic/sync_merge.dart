/// Fusion de deux séries d'éléments (téléphone et web, par le PC) : élément par élément, le plus
/// récemment enregistré gagne ; ce qui n'existe que d'un côté est gardé. Une suppression notée
/// (identifiant et jour) retire l'élément partout, sauf s'il a été enregistré après elle.
library;

import 'item.dart';

/// Résultat d'une fusion : la liste fusionnée et ce qui a bougé du côté local.
class SyncResult {
  const SyncResult({
    required this.items,
    this.added = 0,
    this.updated = 0,
    this.removed = 0,
    this.deleted = const {},
  });

  final List<JalonItem> items;

  /// Éléments qui n'existaient que de l'autre côté.
  final int added;

  /// Éléments locaux remplacés par une version plus récente de l'autre côté.
  final int updated;

  /// Éléments locaux retirés parce qu'ils ont été supprimés ailleurs.
  final int removed;

  /// Suppressions connues des deux côtés après la fusion.
  final Map<String, DateTime> deleted;

  bool get changedLocal => added + updated + removed > 0;
}

/// Suppressions gardées six mois : au-delà, un appareil resté éteint aussi longtemps ressusciterait
/// l'élément, ce qui est préférable à une liste qui grossit sans fin.
const deletedKeepDays = 183;

Map<String, DateTime> pruneDeleted(Map<String, DateTime> pDeleted, DateTime pNow) {
  final vLimit = pNow.subtract(const Duration(days: deletedKeepDays));

  return {
    for (final vEntry in pDeleted.entries)
      if (vEntry.value.isAfter(vLimit)) vEntry.key: vEntry.value,
  };
}

Map<String, DateTime> deletedFromJson(Object? pJson) {
  if (pJson is! Map) {
    return {};
  }

  return {
    for (final vEntry in pJson.entries)
      if (vEntry.key is String && vEntry.value is String)
        if (DateTime.tryParse(vEntry.value as String) case final DateTime vWhen)
          vEntry.key as String: vWhen,
  };
}

Map<String, Object?> deletedToJson(Map<String, DateTime> pDeleted) => {
  for (final vEntry in pDeleted.entries) vEntry.key: vEntry.value.toUtc().toIso8601String(),
};

/// Fusionne [pLocal] avec [pRemote]. Un élément sans date d'enregistrement est le plus ancien ; à
/// date égale, la version locale reste. L'ordre local est gardé, les nouveautés viennent à la fin.
/// [pLocalDeleted] et [pRemoteDeleted] sont les suppressions notées de chaque côté.
SyncResult mergeItems(
  List<JalonItem> pLocal,
  List<JalonItem> pRemote, {
  Map<String, DateTime> pLocalDeleted = const {},
  Map<String, DateTime> pRemoteDeleted = const {},
}) {
  final vDeleted = {...pRemoteDeleted};
  for (final vEntry in pLocalDeleted.entries) {
    final vOther = vDeleted[vEntry.key];
    if (vOther == null || vEntry.value.isAfter(vOther)) {
      vDeleted[vEntry.key] = vEntry.value;
    }
  }
  bool gone(JalonItem pItem) {
    final vWhen = vDeleted[pItem.id];
    if (vWhen == null) {
      return false;
    }
    final vSaved = pItem.updatedAt;

    return vSaved == null || !vSaved.isAfter(vWhen);
  }

  final vRemote = {for (final vItem in pRemote) vItem.id: vItem};
  final vLocalIds = {for (final vItem in pLocal) vItem.id};
  var rUpdated = 0;
  var rRemoved = 0;
  final rItems = <JalonItem>[];
  for (final vItem in pLocal) {
    final vOther = vRemote[vItem.id];
    final vBest = vOther != null && _isNewer(vOther, vItem) ? vOther : vItem;
    if (gone(vBest)) {
      rRemoved++;
    } else if (identical(vBest, vItem)) {
      rItems.add(vItem);
    } else {
      rItems.add(vBest);
      rUpdated++;
    }
  }
  var rAdded = 0;
  for (final vItem in pRemote) {
    if (!vLocalIds.contains(vItem.id) && !gone(vItem)) {
      rItems.add(vItem);
      rAdded++;
    }
  }

  return SyncResult(
    items: rItems,
    added: rAdded,
    updated: rUpdated,
    removed: rRemoved,
    deleted: vDeleted,
  );
}

bool _isNewer(JalonItem pCandidate, JalonItem pCurrent) {
  final vCandidate = pCandidate.updatedAt;
  final vCurrent = pCurrent.updatedAt;
  if (vCandidate == null) {
    return false;
  }

  return vCurrent == null || vCandidate.isAfter(vCurrent);
}
