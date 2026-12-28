/// Abonnements qui font double emploi (deux services de streaming, deux stockages en ligne) et ce
/// qu'il faut mettre de côté chaque mois pour les paiements qui ne tombent pas tous les mois.
library;

import 'due.dart';
import 'item.dart';
import 'money.dart';

/// Genre de service que deux abonnements peuvent se partager.
enum OverlapKind { streaming, music, storage }

final _kindWords = <OverlapKind, RegExp>{
  OverlapKind.streaming: RegExp(
    r'\b(netflix|disney|prime video|amazon prime|canal|apple tv|paramount|ocs|salto|max|crunchyroll)\b',
  ),
  OverlapKind.music: RegExp(r'\b(spotify|deezer|apple music|youtube premium|qobuz|tidal)\b'),
  OverlapKind.storage: RegExp(r'\b(icloud|google one|dropbox|onedrive|pcloud)\b'),
};

/// Des abonnements du même genre : [items] du plus cher au moins cher, et ce qu'on économise par an
/// en n'en gardant que le plus cher (au moins : garder le moins cher économiserait plus).
class OverlapGroup {
  const OverlapGroup({required this.kind, required this.items, required this.savingYearlyCents});

  final OverlapKind kind;
  final List<JalonItem> items;
  final int savingYearlyCents;
}

/// Les genres où au moins deux abonnements en cours se recoupent, le plus d'économie d'abord.
List<OverlapGroup> overlappingSubscriptions(Iterable<JalonItem> pItems, DateTime pNow) {
  final vActive = [
    for (final vItem in pItems)
      if (vItem.family == DueFamily.subscription &&
          !vItem.stopped &&
          !vItem.isPaused(pNow) &&
          subscriptionYearlyCents(vItem) > 0)
        vItem,
  ];
  final vGroups = <OverlapGroup>[];
  for (final MapEntry(key: vKind, value: vWords) in _kindWords.entries) {
    final vSame = [
      for (final vItem in vActive)
        if (vWords.hasMatch(vItem.name.toLowerCase())) vItem,
    ]..sort((pA, pB) => subscriptionYearlyCents(pB).compareTo(subscriptionYearlyCents(pA)));
    if (vSame.length < 2) {
      continue;
    }
    final vTotal = vSame.fold(0, (pSum, pOne) => pSum + subscriptionYearlyCents(pOne));
    vGroups.add(
      OverlapGroup(
        kind: vKind,
        items: vSame,
        savingYearlyCents: vTotal - subscriptionYearlyCents(vSame.first),
      ),
    );
  }

  return vGroups..sort((pA, pB) => pB.savingYearlyCents.compareTo(pA.savingYearlyCents));
}

/// À mettre de côté chaque mois pour les abonnements payés tous les trois mois ou tous les ans : leur
/// coût annuel divisé par douze, pour qu'un gros prélèvement ne surprenne pas le mois où il tombe.
int annualReserveMonthlyCents(Iterable<JalonItem> pItems, DateTime pNow) {
  var rTotal = 0;
  for (final vItem in pItems) {
    final vPeriod = vItem.period;
    if (vItem.family != DueFamily.subscription ||
        vItem.stopped ||
        vItem.isPaused(pNow) ||
        vPeriod == null ||
        vPeriod == BillingPeriod.monthly) {
      continue;
    }
    rTotal += subscriptionYearlyCents(vItem);
  }

  return (rTotal / 12).round();
}
