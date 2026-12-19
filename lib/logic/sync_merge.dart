/// Fusion de deux séries d'éléments (téléphone et web, par le PC) : élément par élément, le plus
/// récemment enregistré gagne ; ce qui n'existe que d'un côté est gardé. Une suppression n'est pas
/// encore propagée : un élément retiré d'un côté revient depuis l'autre.
library;

import 'item.dart';

/// Résultat d'une fusion : la liste fusionnée et ce qui a bougé du côté local.
class SyncResult {
  const SyncResult({required this.items, this.added = 0, this.updated = 0});

  final List<JalonItem> items;

  /// Éléments qui n'existaient que de l'autre côté.
  final int added;

  /// Éléments locaux remplacés par une version plus récente de l'autre côté.
  final int updated;

  bool get changedLocal => added + updated > 0;
}

/// Fusionne [pLocal] avec [pRemote]. Un élément sans date d'enregistrement est le plus ancien ; à
/// date égale, la version locale reste. L'ordre local est gardé, les nouveautés viennent à la fin.
SyncResult mergeItems(List<JalonItem> pLocal, List<JalonItem> pRemote) {
  final vRemote = {for (final vItem in pRemote) vItem.id: vItem};
  final vLocalIds = {for (final vItem in pLocal) vItem.id};
  var rUpdated = 0;
  final rItems = <JalonItem>[];
  for (final vItem in pLocal) {
    final vOther = vRemote[vItem.id];
    if (vOther != null && _isNewer(vOther, vItem)) {
      rItems.add(vOther);
      rUpdated++;
    } else {
      rItems.add(vItem);
    }
  }
  var rAdded = 0;
  for (final vItem in pRemote) {
    if (!vLocalIds.contains(vItem.id)) {
      rItems.add(vItem);
      rAdded++;
    }
  }

  return SyncResult(items: rItems, added: rAdded, updated: rUpdated);
}

bool _isNewer(JalonItem pCandidate, JalonItem pCurrent) {
  final vCandidate = pCandidate.updatedAt;
  final vCurrent = pCurrent.updatedAt;
  if (vCandidate == null) {
    return false;
  }

  return vCurrent == null || vCandidate.isAfter(vCurrent);
}
