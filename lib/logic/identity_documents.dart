/// Pièces d'identité d'un dossier : type, fin de validité, rappel trois mois avant, et pièces à
/// réunir pour le renouvellement (liste indicative, d'après service-public.fr en décembre 2026).
library;

import 'due.dart';
import 'item.dart';

enum IdentityKind {
  idCard,
  passport,
  drivingLicence,
  other;

  static IdentityKind? fromName(Object? pName) {
    for (final vKind in values) {
      if (vKind.name == pName) {
        return vKind;
      }
    }

    return null;
  }
}

/// Une pièce d'identité : à qui (le dossier), laquelle, et jusqu'à quand elle vaut.
class IdentityDocument {
  const IdentityDocument({
    required this.id,
    required this.folderId,
    required this.kind,
    this.expires,
    this.label = '',
    this.updatedAt,
  });

  final String id;
  final String folderId;
  final IdentityKind kind;

  /// Dernière modification, pour que la synchronisation garde la version la plus récente.
  final DateTime? updatedAt;

  IdentityDocument withUpdatedAt(DateTime pAt) => IdentityDocument(
    id: id,
    folderId: folderId,
    kind: kind,
    expires: expires,
    label: label,
    updatedAt: pAt,
  );

  /// Fin de validité ; null pour une pièce sans fin (ancien permis rose, par exemple).
  final DateTime? expires;

  /// Précision libre (« passeport de secours ») ; jamais de numéro de pièce.
  final String label;

  Map<String, Object?> toJson() => {
    'id': id,
    'folder': folderId,
    'kind': kind.name,
    if (expires case final vDate?) 'expires': dateToJson(vDate),
    if (label.isNotEmpty) 'label': label,
    if (updatedAt case final vAt?) 'at': vAt.toIso8601String(),
  };

  static IdentityDocument? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vFolder = pJson['folder'];
    final vKind = IdentityKind.fromName(pJson['kind']);
    final vLabel = pJson['label'];
    final vAt = pJson['at'];
    if (vId is! String || vFolder is! String || vKind == null) {
      return null;
    }

    return IdentityDocument(
      id: vId,
      folderId: vFolder,
      kind: vKind,
      expires: dateFromJson(pJson['expires']),
      label: vLabel is String ? vLabel : '',
      updatedAt: vAt is String ? DateTime.tryParse(vAt) : null,
    );
  }
}

/// Le renouvellement se prépare trois mois avant la fin de validité.
const identityRenewDays = 90;

/// Rappels avant la fin de validité : trois mois, puis un mois.
const identityRemindDays = [identityRenewDays, 30];

enum IdentityState { valid, renewSoon, expired, noEnd }

IdentityState identityState(IdentityDocument pDocument, DateTime pNow) {
  final vExpires = pDocument.expires;
  if (vExpires == null) {
    return IdentityState.noEnd;
  }
  final vDays = daysUntil(vExpires, pNow);
  if (vDays < 0) {
    return IdentityState.expired;
  }

  return vDays <= identityRenewDays ? IdentityState.renewSoon : IdentityState.valid;
}

/// Ce qu'il faut réunir pour renouveler une pièce ; les libellés sont dans les textes de l'appli.
enum RenewalPiece {
  preRequest,
  appointment,
  oldDocument,
  photo,
  ePhoto,
  addressProof,
  identityProof,
  stampPassport,
  stampLostCard,
  onlineAnts,
}

/// Pièces à réunir pour [pKind], dans l'ordre de la démarche. Rien pour une autre pièce.
List<RenewalPiece> renewalPieces(IdentityKind pKind) => switch (pKind) {
  IdentityKind.idCard => const [
    RenewalPiece.preRequest,
    RenewalPiece.appointment,
    RenewalPiece.oldDocument,
    RenewalPiece.photo,
    RenewalPiece.addressProof,
    RenewalPiece.stampLostCard,
  ],
  IdentityKind.passport => const [
    RenewalPiece.preRequest,
    RenewalPiece.appointment,
    RenewalPiece.oldDocument,
    RenewalPiece.photo,
    RenewalPiece.addressProof,
    RenewalPiece.stampPassport,
  ],
  IdentityKind.drivingLicence => const [
    RenewalPiece.onlineAnts,
    RenewalPiece.ePhoto,
    RenewalPiece.addressProof,
    RenewalPiece.identityProof,
  ],
  IdentityKind.other => const [],
};
