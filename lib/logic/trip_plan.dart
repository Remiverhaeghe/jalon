/// La préparation et les comptes d'un voyage : la liste type selon la destination, les dépenses et
/// le partage entre voyageurs (qui doit combien à qui).
library;

import 'paper_reader.dart' show plainText;
import 'trips.dart';

/// Où l'on va : en France, en Europe ou plus loin (la liste de préparation en dépend).
enum TripZone { france, europe, world }

const _franceWords = {
  'france',
  'paris',
  'corse',
  'bretagne',
  'normandie',
  'alsace',
  'provence',
  'lyon',
  'marseille',
  'bordeaux',
  'nice',
  'toulouse',
  'lille',
  'nantes',
  'strasbourg',
  'dordogne',
  'savoie',
  'vendee',
};

const _europeWords = {
  'europe',
  'italie',
  'espagne',
  'portugal',
  'allemagne',
  'belgique',
  'suisse',
  'grece',
  'croatie',
  'autriche',
  'pays-bas',
  'hollande',
  'irlande',
  'pologne',
  'hongrie',
  'roumanie',
  'norvege',
  'suede',
  'danemark',
  'finlande',
  'islande',
  'luxembourg',
  'malte',
  'chypre',
  'slovenie',
  'rome',
  'venise',
  'florence',
  'milan',
  'naples',
  'sicile',
  'sardaigne',
  'barcelone',
  'madrid',
  'lisbonne',
  'porto',
  'berlin',
  'amsterdam',
  'bruxelles',
  'athenes',
  'prague',
  'vienne',
  'budapest',
  'majorque',
  'crete',
};

/// La zone de [pDestination], reconnue aux noms de pays et de grandes villes ; inconnue, elle compte
/// comme « plus loin », la liste la plus complète.
TripZone tripZoneOf(String pDestination) {
  final vWords = plainText(
    pDestination,
  ).split(RegExp(r'[^a-z-]+')).where((pWord) => pWord.isNotEmpty);
  for (final vWord in vWords) {
    if (_franceWords.contains(vWord)) {
      return TripZone.france;
    }
  }
  for (final vWord in vWords) {
    if (_europeWords.contains(vWord)) {
      return TripZone.europe;
    }
  }

  return TripZone.world;
}

/// Les points de la liste « avant de partir » qui valent pour cette zone : les six de base et les
/// réservations et la valise partout, la carte bancaire hors de France, vaccins et prise loin.
List<TripCheck> tripChecksFor(TripZone pZone) => [
  TripCheck.insurance,
  TripCheck.healthCard,
  TripCheck.visa,
  TripCheck.mailProxy,
  TripCheck.subscriptions,
  TripCheck.medication,
  TripCheck.bookings,
  TripCheck.luggage,
  if (pZone != TripZone.france) TripCheck.bankCard,
  if (pZone == TripZone.world) ...[TripCheck.vaccines, TripCheck.adapter],
];

/// Une dépense du voyage : [planned] quand elle est réservée mais pas encore payée (à payer).
class TripExpense {
  const TripExpense({
    required this.id,
    required this.label,
    required this.cents,
    this.paidBy = '',
    this.planned = false,
    this.currency = '',
    this.foreignCents = 0,
    this.proof,
  });

  final String id;
  final String label;
  final int cents;

  /// Le voyageur qui a avancé l'argent ([Profile.meId], vide, pour « moi »).
  final String paidBy;
  final bool planned;

  /// Le code de la devise quand la dépense est en devise étrangère (« USD »), vide pour l'euro.
  final String currency;

  /// Le montant dans cette devise, en centièmes ; [cents] en est la conversion en euros.
  final int foreignCents;

  /// Le nom du fichier du ticket (photo ou PDF), rangé chiffré chez l'appli ; null sans ticket.
  final String? proof;

  /// La même dépense avec le ticket [pProof], ou sans ticket quand il est nul.
  TripExpense withProof(String? pProof) => TripExpense(
    id: id,
    label: label,
    cents: cents,
    paidBy: paidBy,
    planned: planned,
    currency: currency,
    foreignCents: foreignCents,
    proof: pProof,
  );

  TripExpense copyWith({String? label, int? cents, String? paidBy, bool? planned}) => TripExpense(
    id: id,
    label: label ?? this.label,
    cents: cents ?? this.cents,
    paidBy: paidBy ?? this.paidBy,
    planned: planned ?? this.planned,
    currency: currency,
    foreignCents: foreignCents,
    proof: proof,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    'cents': cents,
    'paidBy': paidBy,
    if (planned) 'planned': true,
    if (currency.isNotEmpty) 'cur': currency,
    if (currency.isNotEmpty) 'fc': foreignCents,
    if (proof != null) 'proof': proof,
  };

  static TripExpense? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vLabel = pJson['label'];
    final vCents = pJson['cents'];
    final vPaidBy = pJson['paidBy'];
    if (vId is! String || vLabel is! String || vCents is! int || vCents <= 0) {
      return null;
    }

    return TripExpense(
      id: vId,
      label: vLabel,
      cents: vCents,
      paidBy: vPaidBy is String ? vPaidBy : '',
      planned: pJson['planned'] == true,
      currency: pJson['cur'] is String ? pJson['cur']! as String : '',
      foreignCents: pJson['fc'] is int ? pJson['fc']! as int : 0,
      proof: pJson['proof'] is String && (pJson['proof']! as String).isNotEmpty
          ? pJson['proof']! as String
          : null,
    );
  }
}

/// Un taux saisi (« 1,08 » euro pour une unité de devise) ; null s'il n'est pas un nombre positif.
double? parseRate(String pText) {
  final vRate = double.tryParse(pText.trim().replaceAll(',', '.'));

  return vRate == null || vRate <= 0 ? null : vRate;
}

/// Un montant en devise étrangère (en centièmes) converti en centimes d'euro au taux [pRate].
int convertToCents(int pForeignCents, double pRate) => (pForeignCents * pRate).round();

/// Un remboursement déjà fait : [from] a rendu [cents] à [to].
class TripRepayment {
  const TripRepayment({required this.from, required this.to, required this.cents});

  final String from;
  final String to;
  final int cents;

  Map<String, Object?> toJson() => {'from': from, 'to': to, 'cents': cents};

  static TripRepayment? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vFrom = pJson['from'];
    final vTo = pJson['to'];
    final vCents = pJson['cents'];
    if (vFrom is! String || vTo is! String || vCents is! int || vCents <= 0) {
      return null;
    }

    return TripRepayment(from: vFrom, to: vTo, cents: vCents);
  }
}

/// Le total déjà dépensé, sans ce qui reste à payer.
int tripSpentCents(Trip pTrip) =>
    pTrip.expenses.where((pOne) => !pOne.planned).fold(0, (pSum, pOne) => pSum + pOne.cents);

/// Ce qui est réservé ou facturé mais pas encore payé.
int tripToPayCents(Trip pTrip) =>
    pTrip.expenses.where((pOne) => pOne.planned).fold(0, (pSum, pOne) => pSum + pOne.cents);

/// Le solde de chaque voyageur : ce qu'il a avancé moins sa part à parts égales. Positif, on lui
/// doit ; négatif, il doit. Le reste d'une division en centimes va aux premiers voyageurs.
Map<String, int> tripBalances(Trip pTrip) {
  final vWho = pTrip.travellers;
  final vBalances = {for (final vId in vWho) vId: 0};
  for (final vExpense in pTrip.expenses.where((pOne) => !pOne.planned)) {
    final vPayer = vWho.contains(vExpense.paidBy) ? vExpense.paidBy : vWho.first;
    vBalances[vPayer] = vBalances[vPayer]! + vExpense.cents;
    final vShare = vExpense.cents ~/ vWho.length;
    final vRest = vExpense.cents % vWho.length;
    for (var vAt = 0; vAt < vWho.length; vAt++) {
      final vPart = vShare + (vAt < vRest ? 1 : 0);
      vBalances[vWho[vAt]] = vBalances[vWho[vAt]]! - vPart;
    }
  }

  for (final vPaid in pTrip.repayments) {
    if (vBalances.containsKey(vPaid.from) && vBalances.containsKey(vPaid.to)) {
      vBalances[vPaid.from] = vBalances[vPaid.from]! + vPaid.cents;
      vBalances[vPaid.to] = vBalances[vPaid.to]! - vPaid.cents;
    }
  }

  return vBalances;
}

/// Un remboursement : [from] doit [cents] à [to].
class TripTransfer {
  const TripTransfer({required this.from, required this.to, required this.cents});

  final String from;
  final String to;
  final int cents;
}

/// Les remboursements qui soldent les comptes, en peu de virements : le plus endetté rembourse le
/// plus créancier, et ainsi de suite.
List<TripTransfer> tripSettlements(Trip pTrip) {
  final vDebtors = <MapEntry<String, int>>[];
  final vCreditors = <MapEntry<String, int>>[];
  for (final vEntry in tripBalances(pTrip).entries) {
    if (vEntry.value < 0) {
      vDebtors.add(MapEntry(vEntry.key, -vEntry.value));
    } else if (vEntry.value > 0) {
      vCreditors.add(vEntry);
    }
  }
  vDebtors.sort((pA, pB) => pB.value.compareTo(pA.value));
  vCreditors.sort((pA, pB) => pB.value.compareTo(pA.value));
  final rTransfers = <TripTransfer>[];
  var vD = 0;
  var vC = 0;
  var vDebt = vDebtors.isEmpty ? 0 : vDebtors.first.value;
  var vCredit = vCreditors.isEmpty ? 0 : vCreditors.first.value;
  while (vD < vDebtors.length && vC < vCreditors.length) {
    final vPay = vDebt < vCredit ? vDebt : vCredit;
    rTransfers.add(TripTransfer(from: vDebtors[vD].key, to: vCreditors[vC].key, cents: vPay));
    vDebt -= vPay;
    vCredit -= vPay;
    if (vDebt == 0 && ++vD < vDebtors.length) {
      vDebt = vDebtors[vD].value;
    }
    if (vCredit == 0 && ++vC < vCreditors.length) {
      vCredit = vCreditors[vC].value;
    }
  }

  return rTransfers;
}
