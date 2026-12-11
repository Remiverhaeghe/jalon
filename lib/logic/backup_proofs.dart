import 'dart:convert';
import 'dart:typed_data';

/// Pièces jointes (photos et PDF) rangées dans la sauvegarde chiffrée : nom de fichier vers contenu
/// en base64. Seule la sauvegarde chiffrée les emporte, jamais le texte en clair.
Map<String, String> encodeProofs(Map<String, Uint8List> pProofs) => {
  for (final vEntry in pProofs.entries) vEntry.key: base64Encode(vEntry.value),
};

/// Relit les pièces d'une sauvegarde ; une entrée abîmée est ignorée plutôt que de tout refuser.
Map<String, Uint8List> decodeProofs(Object? pJson) {
  final rProofs = <String, Uint8List>{};
  if (pJson is! Map<String, Object?>) {
    return rProofs;
  }
  for (final vEntry in pJson.entries) {
    final vValue = vEntry.value;
    if (vValue is! String) {
      continue;
    }
    try {
      rProofs[vEntry.key] = base64Decode(vValue);
    } on FormatException {
      continue;
    }
  }

  return rProofs;
}
