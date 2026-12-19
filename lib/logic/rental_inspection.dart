/// États des lieux d'un logement loué : à l'entrée et à la sortie du locataire, pièce par pièce,
/// avec des photos. La comparaison entrée et sortie dit ce qui s'est dégradé ; ce n'est qu'un
/// repère, la retenue sur le dépôt de garantie se décide avec le locataire.
library;

import 'item.dart';

enum InspectionKind {
  entry,
  exit;

  static InspectionKind? fromName(Object? pName) =>
      values.where((pKind) => pKind.name == pName).firstOrNull;
}

/// État d'une pièce, du meilleur au pire.
enum RoomState {
  good,
  worn,
  damaged;

  static RoomState? fromName(Object? pName) =>
      values.where((pState) => pState.name == pName).firstOrNull;
}

class RoomCheck {
  const RoomCheck({required this.name, this.state = RoomState.good, this.note = ''});

  final String name;
  final RoomState state;
  final String note;

  Map<String, Object?> toJson() => {
    'name': name,
    'state': state.name,
    if (note.isNotEmpty) 'note': note,
  };

  static RoomCheck? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vName = pJson['name'];
    final vNote = pJson['note'];
    if (vName is! String || vName.trim().isEmpty) {
      return null;
    }

    return RoomCheck(
      name: vName,
      state: RoomState.fromName(pJson['state']) ?? RoomState.good,
      note: vNote is String ? vNote : '',
    );
  }
}

class RentalInspection {
  const RentalInspection({
    required this.id,
    required this.unitId,
    required this.kind,
    required this.date,
    this.tenant = '',
    this.rooms = const [],
    this.notes = '',
    this.photos = const [],
  });

  final String id;
  final String unitId;
  final InspectionKind kind;
  final DateTime date;
  final String tenant;
  final List<RoomCheck> rooms;
  final String notes;

  /// Photos et PDF joints, par nom de fichier.
  final List<String> photos;

  RentalInspection copyWith({
    InspectionKind? kind,
    DateTime? date,
    String? tenant,
    List<RoomCheck>? rooms,
    String? notes,
    List<String>? photos,
  }) => RentalInspection(
    id: id,
    unitId: unitId,
    kind: kind ?? this.kind,
    date: date ?? this.date,
    tenant: tenant ?? this.tenant,
    rooms: rooms ?? this.rooms,
    notes: notes ?? this.notes,
    photos: photos ?? this.photos,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'unit': unitId,
    'kind': kind.name,
    'date': dateToJson(date),
    if (tenant.isNotEmpty) 'tenant': tenant,
    if (rooms.isNotEmpty) 'rooms': [for (final vRoom in rooms) vRoom.toJson()],
    if (notes.isNotEmpty) 'notes': notes,
    if (photos.isNotEmpty) 'photos': photos,
  };

  static RentalInspection? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vUnit = pJson['unit'];
    final vKind = InspectionKind.fromName(pJson['kind']);
    final vDate = dateFromJson(pJson['date']);
    final vTenant = pJson['tenant'];
    final vRooms = pJson['rooms'];
    final vNotes = pJson['notes'];
    final vPhotos = pJson['photos'];
    if (vId is! String || vUnit is! String || vKind == null || vDate == null) {
      return null;
    }

    return RentalInspection(
      id: vId,
      unitId: vUnit,
      kind: vKind,
      date: vDate,
      tenant: vTenant is String ? vTenant : '',
      rooms: vRooms is List
          ? vRooms.map(RoomCheck.fromJson).whereType<RoomCheck>().toList()
          : const [],
      notes: vNotes is String ? vNotes : '',
      photos: vPhotos is List
          ? [
              for (final vName in vPhotos)
                if (vName is String) vName,
            ]
          : const [],
    );
  }
}

/// Pièces de la sortie dont l'état est pire qu'à l'entrée, reconnues à leur nom (sans tenir compte
/// des majuscules ni des espaces autour). Une pièce absente de l'entrée n'est pas comparée.
List<RoomCheck> worsenedRooms(RentalInspection pEntry, RentalInspection pExit) {
  String key(String pName) => pName.trim().toLowerCase();
  final vBefore = {for (final vRoom in pEntry.rooms) key(vRoom.name): vRoom.state};

  return [
    for (final vRoom in pExit.rooms)
      if (vBefore[key(vRoom.name)] case final RoomState vOld when vRoom.state.index > vOld.index)
        vRoom,
  ];
}

/// L'état des lieux d'entrée qui correspond à une sortie : le plus récent du même logement, daté au
/// plus tard du jour de la sortie ; null sans entrée.
RentalInspection? entryFor(Iterable<RentalInspection> pAll, RentalInspection pExit) {
  RentalInspection? rBest;
  for (final vOne in pAll) {
    if (vOne.unitId != pExit.unitId ||
        vOne.kind != InspectionKind.entry ||
        vOne.date.isAfter(pExit.date)) {
      continue;
    }
    if (rBest == null || vOne.date.isAfter(rBest.date)) {
      rBest = vOne;
    }
  }

  return rBest;
}
