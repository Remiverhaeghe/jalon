/// Journal des modifications d'un élément : à chaque enregistrement, ce qui a changé (nom, montant,
/// échéance, préavis, rythme, arrêt, pause) est noté avec le jour, l'ancienne et la nouvelle valeur.
library;

import 'item.dart';

/// Nombre de modifications gardées par élément : les plus récentes.
const maxItemChanges = 40;

/// Ce qui diffère entre [pOld] et [pNew], daté de [pNow].
///
/// Un changement de montant déjà noté dans les changements de prix n'est pas répété.
List<ItemChange> diffItem(JalonItem pOld, JalonItem pNew, DateTime pNow) {
  final rChanges = <ItemChange>[];
  void note<T>(ItemChangeKind pKind, T? pFrom, T? pTo, String Function(T) pText) {
    if (pFrom == pTo) {
      return;
    }
    rChanges.add(
      ItemChange(
        date: pNow,
        kind: pKind,
        from: pFrom == null ? null : pText(pFrom),
        to: pTo == null ? null : pText(pTo),
      ),
    );
  }

  String same(String pValue) => pValue;
  String number(int pValue) => pValue.toString();
  String day(DateTime pValue) => dateToJson(pValue);

  note(ItemChangeKind.name, pOld.name, pNew.name, same);
  if (pNew.priceChanges.length <= pOld.priceChanges.length) {
    note(ItemChangeKind.amount, pOld.amountCents, pNew.amountCents, number);
  }
  note(ItemChangeKind.period, pOld.period, pNew.period, (pPeriod) => pPeriod.name);
  note(ItemChangeKind.renewal, pOld.renewal, pNew.renewal, day);
  note(ItemChangeKind.notice, pOld.noticeDays, pNew.noticeDays, number);
  note(ItemChangeKind.everyMonths, pOld.everyMonths, pNew.everyMonths, number);
  note(ItemChangeKind.everyKm, pOld.everyKm, pNew.everyKm, number);
  note(ItemChangeKind.stopped, pOld.stopped, pNew.stopped, (pValue) => pValue.toString());
  note(ItemChangeKind.paused, pOld.pausedUntil, pNew.pausedUntil, day);

  // Passages d'entretien ajoutés ou retirés, repérés par leur contenu (jour, coût, kilométrage)
  String key(DoneEntry pEntry) => pEntry.toJson().toString();
  final vOldKeys = pOld.history.map(key).toSet();
  final vNewKeys = pNew.history.map(key).toSet();
  for (final vEntry in pNew.history) {
    if (!vOldKeys.contains(key(vEntry))) {
      note<String>(ItemChangeKind.done, null, dateToJson(vEntry.date), same);
    }
  }
  for (final vEntry in pOld.history) {
    if (!vNewKeys.contains(key(vEntry))) {
      note<String>(ItemChangeKind.done, dateToJson(vEntry.date), null, same);
    }
  }

  return rChanges;
}

/// [pNew] avec le journal de [pOld] prolongé de ce qui a changé ; seuls les [maxItemChanges]
/// derniers sont gardés. Le journal de [pNew] est ignoré : un formulaire qui reconstruit l'élément
/// ne le connaît pas.
JalonItem withChanges(JalonItem pOld, JalonItem pNew, DateTime pNow) {
  final vDiff = diffItem(pOld, pNew, pNow);
  if (vDiff.isEmpty) {
    return pNew.copyWith(changes: pOld.changes);
  }
  final vAll = [...pOld.changes, ...vDiff];

  return pNew.copyWith(
    changes: vAll.length > maxItemChanges ? vAll.sublist(vAll.length - maxItemChanges) : vAll,
  );
}
