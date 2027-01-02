/// Voyages : une destination, des dates, qui part, et ce qui peut coincer avant le départ (pièce
/// d'identité périmée au retour ou juste après, pièce absente).
library;

import 'due.dart';
import 'identity_documents.dart';
import 'item.dart';
import 'papers.dart';
import 'profiles.dart';
import 'trip_plan.dart';

/// Ce qu'on vérifie avant de partir.
enum TripCheck {
  insurance,
  healthCard,
  visa,
  mailProxy,
  subscriptions,
  medication,
  bookings,
  luggage,
  bankCard,
  vaccines,
  adapter,
}

class Trip {
  const Trip({
    required this.id,
    required this.destination,
    required this.start,
    required this.end,
    this.travellers = const [Profile.meId],
    this.done = const [],
    this.expenses = const [],
    this.repayments = const [],
  });

  final String id;
  final String destination;
  final DateTime start;
  final DateTime end;

  /// Profils qui partent ; [Profile.meId] (vide) pour « moi ».
  final List<String> travellers;

  /// Points de la liste « avant de partir » déjà faits (noms de [TripCheck]).
  final List<String> done;

  /// Dépenses et réservations du voyage, pour le total et le partage entre voyageurs.
  final List<TripExpense> expenses;

  /// Remboursements déjà faits entre voyageurs, qui réduisent ce qui reste à rendre.
  final List<TripRepayment> repayments;

  /// Nombre de points faits sur [TripCheck.values].
  int get doneCount => TripCheck.values.where((vCheck) => done.contains(vCheck.name)).length;

  /// Nombre de points faits parmi [pChecks].
  int doneAmong(List<TripCheck> pChecks) => pChecks.where(isDone).length;

  bool isDone(TripCheck pCheck) => done.contains(pCheck.name);

  Trip copyWith({
    String? destination,
    DateTime? start,
    DateTime? end,
    List<String>? travellers,
    List<String>? done,
    List<TripExpense>? expenses,
    List<TripRepayment>? repayments,
  }) => Trip(
    id: id,
    destination: destination ?? this.destination,
    start: start ?? this.start,
    end: end ?? this.end,
    travellers: travellers ?? this.travellers,
    done: done ?? this.done,
    expenses: expenses ?? this.expenses,
    repayments: repayments ?? this.repayments,
  );

  /// Jours avant le départ ; négatif une fois parti.
  int daysToGo(DateTime pNow) => DateTime.utc(
    start.year,
    start.month,
    start.day,
  ).difference(DateTime.utc(pNow.year, pNow.month, pNow.day)).inDays;

  /// Vrai quand le voyage est fini à la date [pNow].
  bool isOver(DateTime pNow) =>
      DateTime(end.year, end.month, end.day).isBefore(DateTime(pNow.year, pNow.month, pNow.day));

  Map<String, Object?> toJson() => {
    'id': id,
    'destination': destination,
    'start': dateToJson(start),
    'end': dateToJson(end),
    'travellers': travellers,
    if (done.isNotEmpty) 'done': done,
    if (expenses.isNotEmpty) 'expenses': [for (final vOne in expenses) vOne.toJson()],
    if (repayments.isNotEmpty) 'repayments': [for (final vOne in repayments) vOne.toJson()],
  };

  static Trip? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vDestination = pJson['destination'];
    final vStart = dateFromJson(pJson['start']);
    final vEnd = dateFromJson(pJson['end']);
    final vTravellers = pJson['travellers'];
    final vDone = pJson['done'];
    final vExpenses = pJson['expenses'];
    final vRepayments = pJson['repayments'];
    if (vId is! String ||
        vDestination is! String ||
        vDestination.trim().isEmpty ||
        vStart == null ||
        vEnd == null ||
        vEnd.isBefore(vStart)) {
      return null;
    }

    return Trip(
      id: vId,
      destination: vDestination.trim(),
      start: vStart,
      end: vEnd,
      travellers: vTravellers is List && vTravellers.whereType<String>().isNotEmpty
          ? vTravellers.whereType<String>().toList()
          : const [Profile.meId],
      done: vDone is List
          ? [
              for (final vName in vDone.whereType<String>())
                if (TripCheck.values.any((vCheck) => vCheck.name == vName)) vName,
            ]
          : const [],
      expenses: vExpenses is List
          ? [
              for (final vRaw in vExpenses)
                if (TripExpense.fromJson(vRaw) case final TripExpense vOne) vOne,
            ]
          : const [],
      repayments: vRepayments is List
          ? [
              for (final vRaw in vRepayments)
                if (TripRepayment.fromJson(vRaw) case final TripRepayment vOne) vOne,
            ]
          : const [],
    );
  }
}

List<Trip> tripsFromJson(Object? pJson) => [
  if (pJson is List<Object?>)
    for (final vRaw in pJson)
      if (Trip.fromJson(vRaw) case final Trip vTrip) vTrip,
];

List<Object?> tripsToJson(List<Trip> pTrips) => [for (final vTrip in pTrips) vTrip.toJson()];

/// Voyages à venir ou en cours d'abord (le plus proche en tête), puis les finis.
List<Trip> sortedTrips(List<Trip> pTrips, DateTime pNow) {
  final vSorted = [...pTrips]..sort((pA, pB) => pA.start.compareTo(pB.start));

  return [
    for (final vTrip in vSorted)
      if (!vTrip.isOver(pNow)) vTrip,
    for (final vTrip in vSorted.reversed)
      if (vTrip.isOver(pNow)) vTrip,
  ];
}

/// Ce qui peut coincer pour un voyageur.
enum TripProblem { noDocument, expiresBeforeReturn, expiresSoonAfterReturn }

/// Un voyageur et le souci de sa pièce d'identité.
class TripAlert {
  const TripAlert({required this.travellerId, required this.problem, this.document});

  final String travellerId;
  final TripProblem problem;
  final IdentityDocument? document;
}

/// Délai après le retour en deçà duquel certains pays refusent un passeport : six mois.
const tripPassportMarginDays = 180;

/// Alertes d'un voyage : pour chaque voyageur, ses pièces (carte d'identité ou passeport) rangées
/// dans les dossiers qui lui appartiennent. La meilleure pièce (celle qui dure le plus) décide.
List<TripAlert> tripAlerts(
  Trip pTrip,
  List<PaperFolder> pFolders,
  List<IdentityDocument> pIdentities,
) {
  final rAlerts = <TripAlert>[];
  for (final vTraveller in pTrip.travellers) {
    final vFolderIds = {
      for (final vFolder in pFolders)
        if (vFolder.ownerId == vTraveller) vFolder.id,
    };
    final vDocs = [
      for (final vDoc in pIdentities)
        if (vFolderIds.contains(vDoc.folderId) &&
            (vDoc.kind == IdentityKind.passport || vDoc.kind == IdentityKind.idCard))
          vDoc,
    ];
    if (vDocs.isEmpty) {
      rAlerts.add(TripAlert(travellerId: vTraveller, problem: TripProblem.noDocument));
      continue;
    }
    // Une pièce sans fin de validité ne pose jamais de souci
    if (vDocs.any((vDoc) => vDoc.expires == null)) {
      continue;
    }
    final vBest = vDocs.reduce((pA, pB) => pA.expires!.isAfter(pB.expires!) ? pA : pB);
    final vLimit = DateTime(
      pTrip.end.year,
      pTrip.end.month,
      pTrip.end.day + tripPassportMarginDays,
    );
    if (vBest.expires!.isBefore(pTrip.end)) {
      rAlerts.add(
        TripAlert(
          travellerId: vTraveller,
          problem: TripProblem.expiresBeforeReturn,
          document: vBest,
        ),
      );
    } else if (vBest.expires!.isBefore(vLimit)) {
      rAlerts.add(
        TripAlert(
          travellerId: vTraveller,
          problem: TripProblem.expiresSoonAfterReturn,
          document: vBest,
        ),
      );
    }
  }

  return rAlerts;
}

/// Abonnements à mettre en pause pendant un voyage : ceux des voyageurs, en cours, qui ne sont pas
/// déjà en pause jusqu'au retour au moins. Rangés par nom.
List<JalonItem> pausableForTrip(List<JalonItem> pItems, Trip pTrip, DateTime pNow) {
  final vEnd = DateTime(pTrip.end.year, pTrip.end.month, pTrip.end.day);

  return [
    for (final vItem in pItems)
      if (vItem.family == DueFamily.subscription &&
          !vItem.stopped &&
          pTrip.travellers.contains(vItem.ownerId) &&
          !(vItem.isPaused(pNow) && !vItem.pausedUntil!.isBefore(vEnd)))
        vItem,
  ]..sort((pA, pB) => pA.name.toLowerCase().compareTo(pB.name.toLowerCase()));
}
