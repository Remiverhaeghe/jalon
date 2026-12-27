/// Patrimoine : les comptes et placements saisis à la main, séparés en disponible et bloqué, et ce
/// qu'il reste une fois les crédits déduits. Tout reste sur le téléphone.
library;

enum HoldingKind { available, blocked }

/// Un compte ou un placement.
class Holding {
  const Holding({
    required this.id,
    required this.name,
    required this.kind,
    required this.cents,
    this.ownerId = '',
  });

  final String id;
  final String name;
  final HoldingKind kind;
  final int cents;
  final String ownerId;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'kind': kind.name,
    'cents': cents,
    if (ownerId.isNotEmpty) 'owner': ownerId,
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
  const NetWorthPoint({required this.month, required this.netCents});

  final DateTime month;
  final int netCents;

  Map<String, Object?> toJson() => {'m': '${month.year}-${month.month}', 'n': netCents};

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

    return NetWorthPoint(month: DateTime(vYear, vMonth), netCents: vNet);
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
List<NetWorthPoint> recordNetWorth(List<NetWorthPoint> pHistory, DateTime pNow, int pNetCents) {
  final vMonth = DateTime(pNow.year, pNow.month);
  final vAll = [
    for (final vOne in pHistory)
      if (vOne.month != vMonth) vOne,
    NetWorthPoint(month: vMonth, netCents: pNetCents),
  ]..sort((pA, pB) => pA.month.compareTo(pB.month));

  return vAll.length > netWorthHistoryMonths
      ? vAll.sublist(vAll.length - netWorthHistoryMonths)
      : vAll;
}

/// Part de l'objectif atteinte par [pNetCents], de 0 à 1 ; 0 sans objectif ou en dessous de zéro.
double goalProgress(int pNetCents, int pGoalCents) =>
    pGoalCents <= 0 ? 0 : (pNetCents / pGoalCents).clamp(0, 1).toDouble();
