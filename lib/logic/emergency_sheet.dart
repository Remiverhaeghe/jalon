import 'due.dart';
import 'item.dart';
import 'people.dart';

/// Ce qu'un proche doit trouver en cas d'urgence : qui joindre, et les contrats à connaître.
class EmergencySheet {
  const EmergencySheet({required this.people, required this.contracts});

  /// Personnes avec au moins un moyen de les joindre, dans l'ordre des rôles.
  final List<Person> people;

  /// Abonnements et contrats en cours qui ont une référence ou un contact à appeler.
  final List<JalonItem> contracts;

  bool get isEmpty => people.isEmpty && contracts.isEmpty;
}

/// Construit la fiche d'urgence : les proches joignables et les contrats avec référence ou contact.
/// Les éléments arrêtés et les entretiens ou garanties n'y figurent pas.
EmergencySheet buildEmergencySheet(Iterable<JalonItem> pItems, Iterable<Person> pPeople) {
  final vPeople = sortedPeople([
    for (final vPerson in pPeople)
      if (vPerson.phone.isNotEmpty || vPerson.mobile.isNotEmpty || vPerson.email.isNotEmpty)
        vPerson,
  ]);
  final vContracts =
      pItems
          .where(
            (vItem) =>
                vItem.family == DueFamily.subscription &&
                !vItem.stopped &&
                (vItem.reference.isNotEmpty || vItem.contact.isNotEmpty),
          )
          .toList()
        ..sort((pA, pB) => pA.name.toLowerCase().compareTo(pB.name.toLowerCase()));

  return EmergencySheet(people: vPeople, contracts: vContracts);
}
