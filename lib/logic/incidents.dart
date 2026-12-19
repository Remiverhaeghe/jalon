/// Sinistres : un dégât ou un vol à déclarer à l'assureur. Les délais minimums du Code des
/// assurances (art. L113-2) : 5 jours ouvrés en général, 2 pour un vol, 30 jours pour une
/// catastrophe naturelle à partir de l'arrêté. Un contrat peut prévoir plus long, jamais moins ;
/// la date affichée est donc la plus tôt possible, à confronter au contrat.
library;

import 'french_days.dart';
import 'item.dart';

enum IncidentKind {
  general(5),
  theft(2),
  naturalDisaster(30);

  const IncidentKind(this.days);

  /// Délai minimal de déclaration : en jours ouvrés, sauf catastrophe naturelle (jours).
  final int days;

  static IncidentKind? fromName(Object? pName) {
    for (final vKind in values) {
      if (vKind.name == pName) {
        return vKind;
      }
    }

    return null;
  }
}

class Incident {
  const Incident({
    required this.id,
    required this.title,
    required this.kind,
    required this.discoveredOn,
    this.insurer = '',
    this.declaredOn,
    this.closedOn,
    this.receivedCents,
    this.photos = const [],
  });

  final String id;
  final String title;
  final IncidentKind kind;

  /// Jour où le sinistre a été découvert (pour une catastrophe naturelle : l'arrêté).
  final DateTime discoveredOn;
  final String insurer;
  final DateTime? declaredOn;
  final DateTime? closedOn;

  /// Indemnité reçue à la clôture, en centimes.
  final int? receivedCents;

  /// Photos et PDF du sinistre (dégâts, constat, courrier de l'assureur), par nom de fichier.
  final List<String> photos;

  bool get isDeclared => declaredOn != null;
  bool get isClosed => closedOn != null;

  /// Dernier jour du délai minimal de déclaration.
  DateTime get deadline => kind == IncidentKind.naturalDisaster
      ? DateTime(discoveredOn.year, discoveredOn.month, discoveredOn.day + kind.days)
      : addBusinessDays(discoveredOn, kind.days);

  /// Jours avant la fin du délai ; null une fois déclaré. Négatif si le délai est passé.
  int? daysLeft(DateTime pNow) {
    if (isDeclared) {
      return null;
    }

    return DateTime(
      deadline.year,
      deadline.month,
      deadline.day,
    ).difference(DateTime(pNow.year, pNow.month, pNow.day)).inDays;
  }

  Incident copyWith({
    DateTime? declaredOn,
    DateTime? closedOn,
    int? receivedCents,
    List<String>? photos,
  }) => Incident(
    id: id,
    title: title,
    kind: kind,
    discoveredOn: discoveredOn,
    insurer: insurer,
    declaredOn: declaredOn ?? this.declaredOn,
    closedOn: closedOn ?? this.closedOn,
    receivedCents: receivedCents ?? this.receivedCents,
    photos: photos ?? this.photos,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'kind': kind.name,
    'discovered': dateToJson(discoveredOn),
    if (insurer.isNotEmpty) 'insurer': insurer,
    if (declaredOn != null) 'declared': dateToJson(declaredOn!),
    if (closedOn != null) 'closed': dateToJson(closedOn!),
    if (receivedCents != null) 'received': receivedCents,
    if (photos.isNotEmpty) 'photos': photos,
  };

  static Incident? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vTitle = pJson['title'];
    final vKind = IncidentKind.fromName(pJson['kind']);
    final vDiscovered = dateFromJson(pJson['discovered']);
    final vInsurer = pJson['insurer'];
    final vReceived = pJson['received'];
    final vPhotos = pJson['photos'];
    if (vId is! String || vTitle is! String || vKind == null || vDiscovered == null) {
      return null;
    }

    return Incident(
      id: vId,
      title: vTitle,
      kind: vKind,
      discoveredOn: vDiscovered,
      insurer: vInsurer is String ? vInsurer : '',
      declaredOn: dateFromJson(pJson['declared']),
      closedOn: dateFromJson(pJson['closed']),
      receivedCents: vReceived is int && vReceived >= 0 ? vReceived : null,
      photos: vPhotos is List
          ? [
              for (final vName in vPhotos)
                if (vName is String) vName,
            ]
          : const [],
    );
  }
}

List<Incident> incidentsFromJson(Object? pJson) => pJson is List
    ? [
        for (final vOne in pJson)
          if (Incident.fromJson(vOne) case final Incident vIncident) vIncident,
      ]
    : const [];

Object incidentsToJson(List<Incident> pIncidents) => [
  for (final vIncident in pIncidents) vIncident.toJson(),
];

/// Les sinistres ouverts pas encore déclarés, le délai le plus court d'abord.
List<Incident> toDeclare(Iterable<Incident> pIncidents) {
  final rList = [
    for (final vIncident in pIncidents)
      if (!vIncident.isDeclared && !vIncident.isClosed) vIncident,
  ]..sort((pA, pB) => pA.deadline.compareTo(pB.deadline));

  return rList;
}
