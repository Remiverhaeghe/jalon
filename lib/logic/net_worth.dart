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
  });

  final int availableCents;
  final int blockedCents;
  final int debtCents;

  int get totalCents => availableCents + blockedCents;
  int get netCents => totalCents - debtCents;

  /// Part du disponible dans le total, de 0 à 1 ; 0 sans rien ou quand le total n'est pas positif.
  double get availableShare => totalCents <= 0 ? 0 : availableCents / totalCents;
}

/// Le patrimoine de [pHoldings] avec [pDebtCents] de crédits restant dus.
NetWorth netWorthOf(Iterable<Holding> pHoldings, {int pDebtCents = 0}) {
  var vAvailable = 0;
  var vBlocked = 0;
  for (final vOne in pHoldings) {
    if (vOne.kind == HoldingKind.blocked) {
      vBlocked += vOne.cents;
    } else {
      vAvailable += vOne.cents;
    }
  }

  return NetWorth(availableCents: vAvailable, blockedCents: vBlocked, debtCents: pDebtCents);
}
