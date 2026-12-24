import 'dart:convert';
import 'dart:typed_data';

/// Enveloppe d'un papier envoyé seul au PC : le nom du fichier rangé et son contenu en base 64.
/// Elle se chiffre ensuite pour la clé de récupération, comme la sauvegarde ; le script
/// `dechiffrer_sauvegarde.py` la reconnaît et réécrit le fichier d'origine.
String paperEnvelopeJson(String pName, Uint8List pBytes) => jsonEncode({
  'papier': {'nom': pName, 'donnees': base64Encode(pBytes)},
});
