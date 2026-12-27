import 'due.dart';
import 'item.dart';
import 'money.dart';

/// Un travaux à prévoir : un nom, l'année visée et une estimation en centimes.
class HomeWork {
  const HomeWork({
    required this.id,
    required this.name,
    required this.year,
    required this.estimateCents,
  });

  final String id;
  final String name;
  final int year;
  final int estimateCents;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'year': year,
    'estimate': estimateCents,
  };

  static HomeWork? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vName = pJson['name'];
    final vYear = pJson['year'];
    final vEstimate = pJson['estimate'];
    if (vId is! String || vName is! String || vYear is! int || vEstimate is! int) {
      return null;
    }

    return HomeWork(id: vId, name: vName, year: vYear, estimateCents: vEstimate);
  }
}

List<HomeWork> worksFromJson(Object? pJson) => [
  if (pJson is List<Object?>)
    for (final vRaw in pJson)
      if (HomeWork.fromJson(vRaw) case final HomeWork vWork) vWork,
];

List<Object?> worksToJson(List<HomeWork> pWorks) => [for (final vWork in pWorks) vWork.toJson()];

/// Une année du tableau : ce qui revient chaque année et les travaux prévus cette année-là.
class HomeYear {
  const HomeYear({required this.year, required this.recurringCents, required this.works});

  final int year;
  final int recurringCents;
  final List<HomeWork> works;

  int get worksCents => works.fold(0, (pSum, pWork) => pSum + pWork.estimateCents);

  int get totalCents => recurringCents + worksCents;
}

/// Tableau des [pYears] prochaines années du groupe [pGroup] : abonnements et contrats en cours,
/// entretiens (coût moyen ramené à un an), plus les travaux prévus. Les travaux de l'année en
/// cours ou d'avant comptent dans la première année.
List<HomeYear> homeYears(
  Iterable<JalonItem> pItems,
  List<HomeWork> pWorks,
  String pGroup,
  DateTime pNow, {
  int pYears = 5,
}) {
  final vInGroup = [
    for (final vItem in pItems)
      if (vItem.group == pGroup) vItem,
  ];
  final vRecurring = yearlyCents(vInGroup, pNow: pNow) + upkeepYearlyCents(vInGroup);

  return [
    for (var vOffset = 0; vOffset < pYears; vOffset++)
      HomeYear(
        year: pNow.year + vOffset,
        recurringCents: vRecurring,
        works: [
          for (final vWork in pWorks)
            if (vWork.year == pNow.year + vOffset || (vOffset == 0 && vWork.year < pNow.year))
              vWork,
        ],
      ),
  ];
}

/// Un équipement qui a un certain âge, d'après sa date d'achat.
class AgedEquipment {
  const AgedEquipment({required this.name, required this.purchased, required this.years});

  final String name;
  final DateTime purchased;
  final int years;
}

/// Les garanties du groupe [pGroup] dont l'achat date d'au moins [pMinYears] ans, du plus ancien au
/// plus récent. L'âge seul ne dit pas qu'un équipement va lâcher : c'est une raison d'y penser.
List<AgedEquipment> agedEquipment(
  Iterable<JalonItem> pItems,
  String pGroup,
  DateTime pNow, {
  required int pMinYears,
}) {
  final rFound = <AgedEquipment>[];
  for (final vItem in pItems) {
    final vBought = vItem.purchased;
    if (vItem.group != pGroup || vItem.family != DueFamily.warranty || vBought == null) {
      continue;
    }
    var vYears = pNow.year - vBought.year;
    if (DateTime(pNow.year, vBought.month, vBought.day).isAfter(pNow)) {
      vYears--;
    }
    if (vYears >= pMinYears) {
      rFound.add(AgedEquipment(name: vItem.name, purchased: vBought, years: vYears));
    }
  }
  rFound.sort((pA, pB) => pB.years.compareTo(pA.years));

  return rFound;
}

/// Ce que coûte la maison par mètre carré, en centimes arrondis ; null sans surface.
int? costPerSquareMeterCents(int pTotalCents, int pSquareMeters) =>
    pSquareMeters <= 0 ? null : (pTotalCents / pSquareMeters).round();
