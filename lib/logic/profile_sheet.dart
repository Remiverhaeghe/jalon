/// Fiche d'un profil à montrer ou envoyer à un proche, en lecture seule : les prochaines échéances
/// et les contrats avec une référence ou un contact. Écrite pour être lue sans l'appli.
library;

import 'agenda.dart';
import 'due.dart';
import 'identity_documents.dart';
import 'item.dart';

/// Pièce d'identité à valider, avec le nom du dossier (la personne) à qui elle est.
class SheetIdentity {
  const SheetIdentity({required this.folder, required this.document});

  final String folder;
  final IdentityDocument document;
}

class ProfileSheet {
  const ProfileSheet({
    required this.events,
    required this.contracts,
    this.identities = const [],
  });

  /// Prochaines échéances, la plus proche d'abord.
  final List<DueEvent> events;

  /// Abonnements et contrats en cours qui ont une référence ou un contact.
  final List<JalonItem> contracts;

  /// Pièces d'identité qui ont une fin de validité, la plus proche d'abord.
  final List<SheetIdentity> identities;

  bool get isEmpty => events.isEmpty && contracts.isEmpty && identities.isEmpty;
}

/// Fiche des [pItems] (ceux du profil montré) : au plus [pLimit] échéances à venir.
ProfileSheet buildProfileSheet(
  Iterable<JalonItem> pItems,
  DateTime pNow, {
  int pLimit = 20,
  Iterable<SheetIdentity> pIdentities = const [],
}) {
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

  final vIdentities =
      pIdentities.where((pIdentity) => pIdentity.document.expires != null).toList()..sort(
        (pA, pB) => pA.document.expires!.compareTo(pB.document.expires!),
      );

  return ProfileSheet(events: vEvents, contracts: vContracts, identities: vIdentities);
}
