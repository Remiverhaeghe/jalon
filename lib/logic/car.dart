/// Voiture : contrôle technique, vignette Crit'Air, pneus et carnet de pleins avec la consommation
/// et le coût au kilomètre.
///
/// Règles (service-public.gouv.fr) : premier contrôle technique dans les 6 mois avant le 4e
/// anniversaire de la mise en circulation, puis tous les 2 ans ; Crit'Air des voitures
/// particulières selon le carburant et l'année de première immatriculation.
library;

import 'due.dart';
import 'item.dart';

enum CarFuel {
  petrol,
  diesel,
  hybridPlugin,
  gas,
  electric;

  static CarFuel? fromName(Object? pName) =>
      values.where((pFuel) => pFuel.name == pName).firstOrNull;
}

/// Un plein : le jour, le compteur, les litres (en centilitres) et le prix payé.
class FuelFill {
  const FuelFill({
    required this.date,
    required this.km,
    required this.centiliters,
    required this.costCents,
  });

  final DateTime date;
  final int km;
  final int centiliters;
  final int costCents;

  Map<String, Object?> toJson() => {
    'date': dateToJson(date),
    'km': km,
    'cl': centiliters,
    'cost': costCents,
  };

  static FuelFill? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vDate = dateFromJson(pJson['date']);
    final vKm = pJson['km'];
    final vCl = pJson['cl'];
    final vCost = pJson['cost'];
    if (vDate == null || vKm is! int || vCl is! int || vCost is! int) {
      return null;
    }

    return FuelFill(date: vDate, km: vKm, centiliters: vCl, costCents: vCost);
  }
}

class Car {
  const Car({
    required this.id,
    required this.name,
    required this.fuel,
    required this.firstRegistration,
    this.lastInspection,
    this.tyresOn,
    this.tyresKm,
    this.fills = const [],
    this.ownerId = '',
    this.valueCents,
    this.valueOn,
  });

  final String id;
  final String name;
  final CarFuel fuel;

  /// Valeur estimée de la voiture, en centimes ; null tant qu'elle n'est pas donnée.
  final int? valueCents;

  /// Jour où la valeur a été relevée sur la cote ; null tant qu'elle n'est pas datée.
  final DateTime? valueOn;

  /// Profil à qui appartient la voiture ; vide pour « moi ».
  final String ownerId;

  /// Date de première immatriculation (case B de la carte grise).
  final DateTime firstRegistration;

  /// Dernier contrôle technique passé ; null avant le premier.
  final DateTime? lastInspection;

  /// Pose des pneus actuels : la date et le compteur.
  final DateTime? tyresOn;
  final int? tyresKm;

  final List<FuelFill> fills;

  Car copyWith({
    String? name,
    CarFuel? fuel,
    DateTime? firstRegistration,
    DateTime? lastInspection,
    DateTime? tyresOn,
    int? tyresKm,
    List<FuelFill>? fills,
    String? ownerId,
    int? valueCents,
    DateTime? valueOn,
  }) => Car(
    id: id,
    name: name ?? this.name,
    fuel: fuel ?? this.fuel,
    firstRegistration: firstRegistration ?? this.firstRegistration,
    lastInspection: lastInspection ?? this.lastInspection,
    tyresOn: tyresOn ?? this.tyresOn,
    tyresKm: tyresKm ?? this.tyresKm,
    fills: fills ?? this.fills,
    ownerId: ownerId ?? this.ownerId,
    valueCents: valueCents ?? this.valueCents,
    valueOn: valueOn ?? this.valueOn,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'fuel': fuel.name,
    'first': dateToJson(firstRegistration),
    if (lastInspection != null) 'ct': dateToJson(lastInspection!),
    if (tyresOn != null) 'tyres': dateToJson(tyresOn!),
    if (tyresKm != null) 'tyresKm': tyresKm,
    if (ownerId.isNotEmpty) 'owner': ownerId,
    if (valueCents != null) 'value': valueCents,
    if (valueOn != null) 'valueOn': dateToJson(valueOn!),
    if (fills.isNotEmpty) 'fills': [for (final vFill in fills) vFill.toJson()],
  };

  static Car? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vName = pJson['name'];
    final vFuel = CarFuel.fromName(pJson['fuel']);
    final vFirst = dateFromJson(pJson['first']);
    if (vId is! String || vName is! String || vFuel == null || vFirst == null) {
      return null;
    }
    final vKm = pJson['tyresKm'];
    final vFills = pJson['fills'];

    return Car(
      id: vId,
      name: vName,
      fuel: vFuel,
      firstRegistration: vFirst,
      lastInspection: dateFromJson(pJson['ct']),
      tyresOn: dateFromJson(pJson['tyres']),
      tyresKm: vKm is int ? vKm : null,
      valueCents: pJson['value'] is int ? pJson['value']! as int : null,
      valueOn: dateFromJson(pJson['valueOn']),
      ownerId: pJson['owner'] is String ? (pJson['owner']! as String) : '',
      fills: [
        if (vFills is List)
          for (final vFill in vFills) ?FuelFill.fromJson(vFill),
      ],
    );
  }
}

List<Car> carsFromJson(Object? pJson) => [
  if (pJson is List)
    for (final vCar in pJson) ?Car.fromJson(vCar),
];

Object carsToJson(List<Car> pCars) => [for (final vCar in pCars) vCar.toJson()];

/// Vignette Crit'Air d'une voiture particulière : 0 (verte) à 5, null pour une voiture non classée
/// (immatriculée avant 1997).
int? critAir(CarFuel pFuel, DateTime pFirstRegistration) {
  final vYear = pFirstRegistration.year;
  return switch (pFuel) {
    CarFuel.electric => 0,
    CarFuel.gas || CarFuel.hybridPlugin => 1,
    CarFuel.petrol when vYear >= 2011 => 1,
    CarFuel.petrol when vYear >= 2006 => 2,
    CarFuel.petrol when vYear >= 1997 => 3,
    CarFuel.diesel when vYear >= 2011 => 2,
    CarFuel.diesel when vYear >= 2006 => 3,
    CarFuel.diesel when vYear >= 2001 => 4,
    CarFuel.diesel when vYear >= 1997 => 5,
    _ => null,
  };
}

/// Date limite du prochain contrôle technique : 4 ans après la mise en circulation pour le premier,
/// puis 2 ans après le dernier passé.
DateTime nextInspection(Car pCar) {
  final vFrom = pCar.lastInspection;
  if (vFrom == null) {
    final vFirst = pCar.firstRegistration;

    return DateTime(vFirst.year + 4, vFirst.month, vFirst.day);
  }

  return DateTime(vFrom.year + 2, vFrom.month, vFrom.day);
}

/// Pneus à regarder : 6 ans après leur pose ou 40 000 km plus loin, au premier des deux.
const tyreYears = 6;
const tyreKm = 40000;

/// Vrai quand les pneus ont dépassé [tyreYears] ans ou [tyreKm] km, d'après le dernier plein.
bool tyresDue(Car pCar, DateTime pNow) {
  final vOn = pCar.tyresOn;
  if (vOn == null) {
    return false;
  }
  if (!pNow.isBefore(DateTime(vOn.year + tyreYears, vOn.month, vOn.day))) {
    return true;
  }
  final vKm = pCar.tyresKm;
  final vLast = lastKm(pCar);

  return vKm != null && vLast != null && vLast - vKm >= tyreKm;
}

/// Compteur du dernier plein, null sans plein.
int? lastKm(Car pCar) => pCar.fills.isEmpty
    ? null
    : pCar.fills.map((pFill) => pFill.km).reduce((pA, pB) => pA > pB ? pA : pB);

/// Consommation et coût du carburant sur les pleins notés : le premier plein (rangé par compteur)
/// sert de départ, les suivants sont rapportés à la distance parcourue. Null avec moins de deux
/// pleins ou sans distance.
({double litersPer100, int centsPerKm, int km})? fuelStats(Car pCar) {
  if (pCar.fills.length < 2) {
    return null;
  }
  final vSorted = [...pCar.fills]..sort((pA, pB) => pA.km.compareTo(pB.km));
  final vKm = vSorted.last.km - vSorted.first.km;
  if (vKm <= 0) {
    return null;
  }
  var vCl = 0;
  var vCost = 0;
  for (final vFill in vSorted.skip(1)) {
    vCl += vFill.centiliters;
    vCost += vFill.costCents;
  }

  return (litersPer100: vCl / vKm, centsPerKm: (vCost / vKm).round(), km: vKm);
}

/// Coût complet au kilomètre : le carburant des pleins notés plus les entretiens du groupe du même
/// nom que la voiture, faits pendant la même période (entre le premier et le dernier plein, par
/// kilométrage quand il est connu, par date sinon). Null sans [fuelStats] ou sans entretien chiffré
/// sur la période.
({int centsPerKm, int fuelCents, int upkeepCents, int km})? totalCostPerKm(
  Car pCar,
  Iterable<JalonItem> pItems,
) {
  final vStats = fuelStats(pCar);
  if (vStats == null) {
    return null;
  }
  final vSorted = [...pCar.fills]..sort((pA, pB) => pA.km.compareTo(pB.km));
  final vFirst = vSorted.first;
  final vLast = vSorted.last;
  var vFuel = 0;
  for (final vFill in vSorted.skip(1)) {
    vFuel += vFill.costCents;
  }
  var vUpkeep = 0;
  for (final vItem in pItems) {
    if (vItem.family != DueFamily.upkeep || vItem.group != pCar.name) {
      continue;
    }
    for (final vDone in vItem.history) {
      final vCost = vDone.costCents;
      final vKm = vDone.km;
      if (vCost == null) {
        continue;
      }
      final vInside = vKm != null
          ? vKm > vFirst.km && vKm <= vLast.km
          : !vDone.date.isBefore(vFirst.date) && !vDone.date.isAfter(vLast.date);
      if (vInside) {
        vUpkeep += vCost;
      }
    }
  }
  if (vUpkeep == 0) {
    return null;
  }

  return (
    centsPerKm: ((vFuel + vUpkeep) / vStats.km).round(),
    fuelCents: vFuel,
    upkeepCents: vUpkeep,
    km: vStats.km,
  );
}
