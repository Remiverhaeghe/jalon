import 'dart:convert';
import 'dart:typed_data';

/// Enveloppe d'un papier envoyé seul au PC : le nom du fichier rangé et son contenu en base 64.
/// Elle se chiffre ensuite pour la clé de récupération, comme la sauvegarde ; le script
/// `dechiffrer_sauvegarde.py` la reconnaît et réécrit le fichier d'origine, dans les sous-dossiers
/// de [pFolders] (sujet, sorte, année) quand il y en a.
String paperEnvelopeJson(String pName, Uint8List pBytes, {List<String> pFolders = const []}) =>
    jsonEncode({
      'papier': {
        'nom': pName,
        if (pFolders.isNotEmpty) 'dossier': pFolders,
        'donnees': base64Encode(pBytes),
      },
    });
