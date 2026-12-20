/// Fiche d'un profil à montrer ou envoyer à un proche, en lecture seule : les prochaines échéances
/// et les contrats avec une référence ou un contact. Écrite pour être lue sans l'appli.
library;

import 'agenda.dart';
import 'due.dart';
import 'item.dart';

class ProfileSheet {
  const ProfileSheet({required this.events, required this.contracts});

  /// Prochaines échéances, la plus proche d'abord.
  final List<DueEvent> events;

  /// Abonnements et contrats en cours qui ont une référence ou un contact.
  final List<JalonItem> contracts;

  bool get isEmpty => events.isEmpty && contracts.isEmpty;
}

/// Fiche des [pItems] (ceux du profil montré) : au plus [pLimit] échéances à venir.
ProfileSheet buildProfileSheet(Iterable<JalonItem> pItems, DateTime pNow, {int pLimit = 20}) {
  final vItems = pItems.toList();
  final vEvents = dueEvents(vItems, pNow).take(pLimit).toList();
  final vContracts =
      vItems
          .where(
            (pItem) =>
                pItem.family == DueFamily.subscription &&
                !pItem.stopped &&
                (pItem.reference.isNotEmpty || pItem.contact.isNotEmpty),
          )
          .toList()
        ..sort((pA, pB) => pA.name.toLowerCase().compareTo(pB.name.toLowerCase()));

  return ProfileSheet(events: vEvents, contracts: vContracts);
}
