/// Quel papier garde le contrat de quel abonnement : un abonnement dont le contrat est rangé a un
/// feu vert, les autres un feu orange. Seuls des identifiants sont gardés.
library;

import 'due.dart';
import 'item.dart';

const contractLinksKey = 'contractLinks';

/// Les liens abonnement → papier lus dans les réglages ; ce qui n'est pas du texte est écarté.
Map<String, String> contractLinksFromJson(Object? pJson) => {
  if (pJson is Map<String, Object?>)
    for (final vEntry in pJson.entries)
      if (vEntry.value case final String vPaper when vPaper.isNotEmpty) vEntry.key: vPaper,
};

/// L'état du contrat d'un abonnement : [kept] quand un papier existant le garde.
class ContractState {
  const ContractState({required this.item, required this.kept});

  final JalonItem item;
  final bool kept;
}

/// Les abonnements en cours de [pItems] avec l'état de leur contrat, ceux qui n'ont pas de contrat
/// d'abord. [pPaperIds] sont les papiers qui existent encore ; un lien vers un papier supprimé
/// compte comme un contrat manquant.
List<ContractState> contractStates(
  Iterable<JalonItem> pItems,
  Map<String, String> pLinks,
  Set<String> pPaperIds,
) {
  final vAll = [
    for (final vItem in pItems)
      if (vItem.family == DueFamily.subscription && !vItem.stopped)
        ContractState(
          item: vItem,
          kept: pLinks[vItem.id] != null && pPaperIds.contains(pLinks[vItem.id]),
        ),
  ];
  vAll.sort((pA, pB) => pA.kept == pB.kept ? 0 : (pA.kept ? 1 : -1));

  return vAll;
}
