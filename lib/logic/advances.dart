/// Avances entre proches : de l'argent prêté ou dû, remboursé en une ou plusieurs fois, et le
/// partage d'une dépense à deux. Tout en centimes, tout reste sur le téléphone.
library;

import 'item.dart';

/// Une somme prêtée à quelqu'un ([cents] positif : il me la doit) ou due à quelqu'un ([cents]
/// négatif : je la lui dois). [repaidCents] est ce qui a déjà été rendu, en valeur positive.
class Advance {
  const Advance({
    required this.id,
    required this.who,
    required this.label,
    required this.cents,
    required this.date,
    this.repaidCents = 0,
    this.ownerId = '',
  });

  final String id;
  final String who;
  final String label;
  final int cents;
  final DateTime date;
  final int repaidCents;

  /// Profil à qui appartient l'avance ; vide pour « moi ».
  final String ownerId;

  bool get owedToMe => cents > 0;

  /// Ce qu'il reste à rendre, en centimes positifs.
  int get remainingCents {
    final vLeft = cents.abs() - repaidCents;

    return vLeft > 0 ? vLeft : 0;
  }

  bool get settled => remainingCents == 0;

  /// Nombre de jours depuis l'avance.
  int ageDays(DateTime pNow) => DateTime(
    pNow.year,
    pNow.month,
    pNow.day,
  ).difference(DateTime(date.year, date.month, date.day)).inDays;

  Advance copyWith({int? repaidCents}) => Advance(
    id: id,
    who: who,
    label: label,
    cents: cents,
    date: date,
    repaidCents: repaidCents ?? this.repaidCents,
    ownerId: ownerId,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'who': who,
    'label': label,
    'cents': cents,
    'date': dateToJson(date),
    if (repaidCents > 0) 'repaid': repaidCents,
    if (ownerId.isNotEmpty) 'owner': ownerId,
  };

  static Advance? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vWho = pJson['who'];
    final vLabel = pJson['label'];
    final vCents = pJson['cents'];
    final vDate = dateFromJson(pJson['date']);
    final vRepaid = pJson['repaid'];
    if (vId is! String || vWho is! String || vCents is! int || vCents == 0 || vDate == null) {
      return null;
    }

    return Advance(
      id: vId,
      who: vWho,
      label: vLabel is String ? vLabel : '',
      cents: vCents,
      date: vDate,
      repaidCents: vRepaid is int && vRepaid > 0 ? vRepaid : 0,
      ownerId: pJson['owner'] is String ? (pJson['owner']! as String) : '',
    );
  }
}

List<Advance> advancesFromJson(Object? pJson) => [
  if (pJson is List<Object?>)
    for (final vRaw in pJson)
      if (Advance.fromJson(vRaw) case final Advance vOne) vOne,
];

List<Object?> advancesToJson(List<Advance> pAdvances) => [
  for (final vOne in pAdvances) vOne.toJson(),
];

/// Au bout de ce nombre de jours, une avance non rendue est « en retard ».
const advanceLateDays = 60;

bool isLate(Advance pAdvance, DateTime pNow) =>
    !pAdvance.settled && pAdvance.ageDays(pNow) >= advanceLateDays;

/// Ce qu'on me doit et ce que je dois, en centimes positifs, sur les avances pas encore rendues.
class AdvanceBalance {
  const AdvanceBalance({required this.owedToMeCents, required this.iOweCents, required this.late});

  final int owedToMeCents;
  final int iOweCents;

  /// Nombre d'avances en retard.
  final int late;

  /// Solde net : positif quand on me doit plus que je ne dois.
  int get netCents => owedToMeCents - iOweCents;
}

AdvanceBalance advanceBalance(Iterable<Advance> pAdvances, DateTime pNow) {
  var rOwed = 0;
  var rOwe = 0;
  var rLate = 0;
  for (final vOne in pAdvances) {
    if (vOne.owedToMe) {
      rOwed += vOne.remainingCents;
    } else {
      rOwe += vOne.remainingCents;
    }
    if (isLate(vOne, pNow)) {
      rLate++;
    }
  }

  return AdvanceBalance(owedToMeCents: rOwed, iOweCents: rOwe, late: rLate);
}

/// Solde net par personne (positif : elle me doit), les non nuls seulement, du plus gros écart au
/// plus petit.
List<(String, int)> balanceByPerson(Iterable<Advance> pAdvances) {
  final vTotals = <String, int>{};
  for (final vOne in pAdvances) {
    vTotals[vOne.who] =
        (vTotals[vOne.who] ?? 0) + (vOne.owedToMe ? vOne.remainingCents : -vOne.remainingCents);
  }
  final rList = [
    for (final vEntry in vTotals.entries)
      if (vEntry.value != 0) (vEntry.key, vEntry.value),
  ]..sort((pA, pB) => pB.$2.abs().compareTo(pA.$2.abs()));

  return rList;
}

/// La part de l'autre dans une dépense de [pTotalCents] payée à deux : la moitié, arrondie au
/// centime supérieur.
int halfShareCents(int pTotalCents) => (pTotalCents.abs() + 1) ~/ 2;
