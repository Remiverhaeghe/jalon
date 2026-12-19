/// Remboursements de santé : ce qui a été payé, ce que la Sécu et la mutuelle ont rendu, et le
/// reste à charge. Un soin sans remboursement noté est « en attente » ; au bout de
/// [pendingLateDays] jours il est signalé, pour aller voir si le dossier n'est pas resté coincé.
library;

import 'item.dart';

/// Au-delà de ce nombre de jours sans remboursement, un soin est signalé en retard.
const pendingLateDays = 30;

class HealthClaim {
  const HealthClaim({
    required this.id,
    required this.label,
    required this.date,
    required this.paidCents,
    this.who = '',
    this.refundedCents,
    this.ownerId = '',
  });

  final String id;

  /// Le soin (« dentiste », « lunettes »).
  final String label;

  /// Qui a été soigné ; vide quand ce n'est pas utile.
  final String who;
  final DateTime date;

  /// Montant avancé, en centimes.
  final int paidCents;

  /// Total remboursé (Sécu et mutuelle) ; null tant qu'il n'est pas arrivé.
  final int? refundedCents;

  /// Profil à qui appartient le soin ; vide pour « moi ».
  final String ownerId;

  bool get isPending => refundedCents == null;

  /// Reste à charge ; null tant que rien n'est remboursé. Jamais négatif.
  int? get outOfPocketCents {
    final vRefunded = refundedCents;

    return vRefunded == null ? null : (paidCents - vRefunded).clamp(0, paidCents);
  }

  HealthClaim withRefund(int pRefundedCents) => HealthClaim(
    id: id,
    label: label,
    date: date,
    paidCents: paidCents,
    who: who,
    refundedCents: pRefundedCents,
    ownerId: ownerId,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    'date': dateToJson(date),
    'paid': paidCents,
    if (who.isNotEmpty) 'who': who,
    if (refundedCents != null) 'refunded': refundedCents,
    if (ownerId.isNotEmpty) 'owner': ownerId,
  };

  static HealthClaim? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vLabel = pJson['label'];
    final vDate = dateFromJson(pJson['date']);
    final vPaid = pJson['paid'];
    final vWho = pJson['who'];
    final vRefunded = pJson['refunded'];
    if (vId is! String || vLabel is! String || vDate == null || vPaid is! int || vPaid < 0) {
      return null;
    }

    return HealthClaim(
      id: vId,
      label: vLabel,
      date: vDate,
      paidCents: vPaid,
      who: vWho is String ? vWho : '',
      refundedCents: vRefunded is int && vRefunded >= 0 ? vRefunded : null,
      ownerId: pJson['owner'] is String ? (pJson['owner']! as String) : '',
    );
  }
}

List<HealthClaim> claimsFromJson(Object? pJson) => pJson is List
    ? [
        for (final vOne in pJson)
          if (HealthClaim.fromJson(vOne) case final HealthClaim vClaim) vClaim,
      ]
    : const [];

Object claimsToJson(List<HealthClaim> pClaims) => [for (final vClaim in pClaims) vClaim.toJson()];

/// Les soins en attente de remboursement depuis plus de [pendingLateDays] jours, du plus ancien au
/// plus récent.
List<HealthClaim> lateClaims(Iterable<HealthClaim> pClaims, DateTime pNow) {
  final vToday = DateTime(pNow.year, pNow.month, pNow.day);
  final rLate = [
    for (final vClaim in pClaims)
      if (vClaim.isPending && vToday.difference(vClaim.date).inDays > pendingLateDays) vClaim,
  ]..sort((pA, pB) => pA.date.compareTo(pB.date));

  return rLate;
}

/// Totaux d'une année : avancé, remboursé, reste à charge (sur les soins remboursés) et avancé
/// encore en attente.
({int paid, int refunded, int outOfPocket, int pending}) claimTotals(
  Iterable<HealthClaim> pClaims,
  int pYear,
) {
  var vPaid = 0;
  var vRefunded = 0;
  var vOut = 0;
  var vPending = 0;
  for (final vClaim in pClaims) {
    if (vClaim.date.year != pYear) {
      continue;
    }
    vPaid += vClaim.paidCents;
    if (vClaim.refundedCents case final int vBack) {
      vRefunded += vBack;
      vOut += vClaim.outOfPocketCents!;
    } else {
      vPending += vClaim.paidCents;
    }
  }

  return (paid: vPaid, refunded: vRefunded, outOfPocket: vOut, pending: vPending);
}
