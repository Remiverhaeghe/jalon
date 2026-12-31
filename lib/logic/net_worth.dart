/// Patrimoine : les comptes et placements saisis à la main, séparés en disponible et bloqué, et ce
/// qu'il reste une fois les crédits déduits. Tout reste sur le téléphone.
library;

enum HoldingKind { available, blocked }

/// Où se trouve l'argent : à la banque, en assurance vie, en bourse (PEA, compte-titres) ou en
/// épargne salariale (PEE, PEI, PERCO).
enum HoldingPlace { bank, lifeInsurance, stocks, employeeSavings }

/// Un compte ou un placement.
class Holding {
  const Holding({
    required this.id,
    required this.name,
    required this.kind,
    required this.cents,
    this.ownerId = '',
    this.place,
    this.updatedOn,
    this.openedOn,
    this.beneficiaryOn,
    this.reference,
  });

  final String id;
  final String name;
  final HoldingKind kind;
  final int cents;
  final String ownerId;

  /// Lieu choisi à la saisie ; null pour un ancien compte, le lieu se lit alors à son nom.
  final HoldingPlace? place;

  /// Jour de la dernière mise à jour de la valeur ; null pour un ancien compte jamais daté.
  final DateTime? updatedOn;

  /// Jour d'ouverture, quand il est connu : il sert aux dates clés (huit ans d'une assurance vie,
  /// cinq ans d'un PEA).
  final DateTime? openedOn;

  /// Jour où la clause bénéficiaire d'une assurance vie a été relue ; null tant qu'elle ne l'a pas été.
  final DateTime? beneficiaryOn;

  /// Les quatre derniers chiffres du numéro de compte lu sur un relevé ; sert à reconnaître le même
  /// compte d'un relevé à l'autre. Jamais le numéro entier.
  final String? reference;

  /// Le même compte avec la clause bénéficiaire relue le jour [pDay].
  Holding beneficiaryChecked(DateTime pDay) => Holding(
    id: id,
    name: name,
    kind: kind,
    cents: cents,
    ownerId: ownerId,
    place: place,
    reference: reference,
    updatedOn: updatedOn,
    openedOn: openedOn,
    beneficiaryOn: DateTime(pDay.year, pDay.month, pDay.day),
  );

  Holding stamped(DateTime pDay) => Holding(
    id: id,
    name: name,
    kind: kind,
    cents: cents,
    ownerId: ownerId,
    place: place,
    reference: reference,
    updatedOn: DateTime(pDay.year, pDay.month, pDay.day),
    openedOn: openedOn,
    beneficiaryOn: beneficiaryOn,
  );

  /// Le même placement avec une nouvelle valeur, datée du jour [pDay].
  Holding withCents(int pCents, DateTime pDay) => Holding(
    id: id,
    name: name,
    kind: kind,
    cents: pCents,
    ownerId: ownerId,
    place: place,
    reference: reference,
    updatedOn: DateTime(pDay.year, pDay.month, pDay.day),
    openedOn: openedOn,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'kind': kind.name,
    'cents': cents,
    if (ownerId.isNotEmpty) 'owner': ownerId,
    if (place != null) 'place': place!.name,
    if (updatedOn != null) 'on': updatedOn!.toIso8601String().substring(0, 10),
    if (openedOn != null) 'open': openedOn!.toIso8601String().substring(0, 10),
    if (beneficiaryOn != null) 'ben': beneficiaryOn!.toIso8601String().substring(0, 10),
    if (reference != null) 'ref': reference,
  };

  static Holding? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vName = pJson['name'];
    final vCents = pJson['cents'];
    if (vId is! String || vName is! String || vCents is! int) {
      return null;
    }
    final vOwner = pJson['owner'];

    return Holding(
      id: vId,
      name: vName,
      kind: pJson['kind'] == HoldingKind.blocked.name ? HoldingKind.blocked : HoldingKind.available,
      cents: vCents,
      ownerId: vOwner is String ? vOwner : '',
      place: HoldingPlace.values.where((pOne) => pOne.name == pJson['place']).firstOrNull,
      updatedOn: pJson['on'] is String ? DateTime.tryParse(pJson['on'] as String) : null,
      openedOn: pJson['open'] is String ? DateTime.tryParse(pJson['open'] as String) : null,
      beneficiaryOn: pJson['ben'] is String ? DateTime.tryParse(pJson['ben'] as String) : null,
      reference: pJson['ref'] is String ? pJson['ref'] as String : null,
    );
  }
}

List<Holding> holdingsFromJson(Object? pJson) => [
  if (pJson is List<Object?>)
    for (final vRaw in pJson)
      if (Holding.fromJson(vRaw) case final Holding vOne) vOne,
];

List<Object?> holdingsToJson(List<Holding> pHoldings) => [
  for (final vOne in pHoldings) vOne.toJson(),
];

/// Le patrimoine d'un jour : disponible, bloqué, total, crédits restant dus et ce qui reste net.
class NetWorth {
  const NetWorth({
    required this.availableCents,
    required this.blockedCents,
    required this.debtCents,
    this.heldCents = 0,
  });

  final int availableCents;
  final int blockedCents;
  final int debtCents;

  /// Argent qu'on a reçu mais qui n'est pas à soi et qu'il faudra rendre (avances « Je dois »).
  final int heldCents;

  int get totalCents => availableCents + blockedCents;
  int get netCents => totalCents - debtCents - heldCents;

  /// Part du disponible dans le total, de 0 à 1 ; 0 sans rien ou quand le total n'est pas positif.
  double get availableShare => totalCents <= 0 ? 0 : availableCents / totalCents;
}

/// Le patrimoine de [pHoldings] avec [pDebtCents] de crédits restant dus et [pHeldCents] d'argent
/// à rendre à un proche.
NetWorth netWorthOf(Iterable<Holding> pHoldings, {int pDebtCents = 0, int pHeldCents = 0}) {
  var vAvailable = 0;
  var vBlocked = 0;
  for (final vOne in pHoldings) {
    if (vOne.kind == HoldingKind.blocked) {
      vBlocked += vOne.cents;
    } else {
      vAvailable += vOne.cents;
    }
  }

  return NetWorth(
    availableCents: vAvailable,
    blockedCents: vBlocked,
    debtCents: pDebtCents,
    heldCents: pHeldCents,
  );
}

/// Le patrimoine net relevé pour un mois : [month] est le premier jour du mois.
class NetWorthPoint {
  const NetWorthPoint({required this.month, required this.netCents, this.places = const {}});

  final DateTime month;
  final int netCents;

  /// Ce que chaque lieu gardait ce mois-là, par nom de [HoldingPlace] ; vide pour les points d'avant
  /// ce suivi.
  final Map<String, int> places;

  Map<String, Object?> toJson() => {
    'm': '${month.year}-${month.month}',
    'n': netCents,
    if (places.isNotEmpty) 'p': places,
  };

  static NetWorthPoint? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vText = pJson['m'];
    final vNet = pJson['n'];
    if (vText is! String || vNet is! int) {
      return null;
    }
    final vParts = vText.split('-');
    final vYear = vParts.length == 2 ? int.tryParse(vParts[0]) : null;
    final vMonth = vParts.length == 2 ? int.tryParse(vParts[1]) : null;
    if (vYear == null || vMonth == null || vMonth < 1 || vMonth > 12) {
      return null;
    }

    final vPlaces = pJson['p'];

    return NetWorthPoint(
      month: DateTime(vYear, vMonth),
      netCents: vNet,
      places: {
        if (vPlaces is Map<String, Object?>)
          for (final vEntry in vPlaces.entries)
            if (vEntry.value is int) vEntry.key: vEntry.value! as int,
      },
    );
  }
}

/// Nombre de mois gardés dans la courbe.
const netWorthHistoryMonths = 24;

List<NetWorthPoint> netWorthHistoryFromJson(Object? pJson) => [
  if (pJson is List<Object?>)
    for (final vRaw in pJson)
      if (NetWorthPoint.fromJson(vRaw) case final NetWorthPoint vOne) vOne,
];

List<Object?> netWorthHistoryToJson(List<NetWorthPoint> pHistory) => [
  for (final vOne in pHistory) vOne.toJson(),
];

/// [pHistory] avec le relevé de [pNow] mis à jour (un seul point par mois), trié par mois et limité
/// aux [netWorthHistoryMonths] derniers.
List<NetWorthPoint> recordNetWorth(
  List<NetWorthPoint> pHistory,
  DateTime pNow,
  int pNetCents, {
  Map<String, int> pPlaces = const {},
}) {
  final vMonth = DateTime(pNow.year, pNow.month);
  final vAll = [
    for (final vOne in pHistory)
      if (vOne.month != vMonth) vOne,
    NetWorthPoint(month: vMonth, netCents: pNetCents, places: pPlaces),
  ]..sort((pA, pB) => pA.month.compareTo(pB.month));

  return vAll.length > netWorthHistoryMonths
      ? vAll.sublist(vAll.length - netWorthHistoryMonths)
      : vAll;
}

/// Ce que garde chaque lieu de [pHoldings], par nom de lieu, prêt à ranger dans un point de la
/// courbe.
Map<String, int> placeCents(List<Holding> pHoldings) => {
  for (final vOne in placeTotals(pHoldings)) vOne.place.name: vOne.cents,
};

/// Part de l'objectif atteinte par [pNetCents], de 0 à 1 ; 0 sans objectif ou en dessous de zéro.
double goalProgress(int pNetCents, int pGoalCents) =>
    pGoalCents <= 0 ? 0 : (pNetCents / pGoalCents).clamp(0, 1).toDouble();

/// Le lieu d'un compte : celui qui a été choisi, sinon celui que son nom annonce (assurance vie,
/// PEA ou bourse, PEE ou PERCO), sinon la banque.
HoldingPlace placeOf(Holding pHolding) {
  final vChosen = pHolding.place;
  if (vChosen != null) {
    return vChosen;
  }
  final vName =
      ' ${pHolding.name.toLowerCase().replaceAll(RegExp(r'[^a-zàâçéèêëîïôûùü0-9]+'), ' ')} ';
  bool has(List<String> pWords) => pWords.any((pWord) => vName.contains(' $pWord '));
  if (vName.contains(' assurance vie ') || has(['av'])) {
    return HoldingPlace.lifeInsurance;
  }
  if (has(['pea', 'pea pme', 'cto', 'bourse', 'titres', 'actions', 'etf'])) {
    return HoldingPlace.stocks;
  }
  if (has(['pee', 'pei', 'perco', 'percol', 'per', 'participation', 'interessement'])) {
    return HoldingPlace.employeeSavings;
  }

  return HoldingPlace.bank;
}

/// Ce que chaque lieu garde : total et nombre de comptes, dans l'ordre banque, assurance vie,
/// bourse, épargne salariale ; un lieu vide n'est pas listé.
List<({HoldingPlace place, int cents, int count})> placeTotals(List<Holding> pHoldings) => [
  for (final vPlace in HoldingPlace.values)
    if (pHoldings.any((pOne) => placeOf(pOne) == vPlace))
      (
        place: vPlace,
        cents: pHoldings
            .where((pOne) => placeOf(pOne) == vPlace)
            .fold(0, (pSum, pOne) => pSum + pOne.cents),
        count: pHoldings.where((pOne) => placeOf(pOne) == vPlace).length,
      ),
];
