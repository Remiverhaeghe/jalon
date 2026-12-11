import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Début de tout fichier de pièce jointe chiffré : un fichier qui ne le porte pas est une ancienne
/// photo en clair, encore lisible et chiffrée à sa première lecture.
const _magic = [0x4a, 0x4c, 0x4e, 0x31]; // « JLN1 »
const _nonceLength = 12;
const _macLength = 16;

/// Vrai quand [pData] a été chiffré par [sealBytes].
bool isSealedBytes(List<int> pData) {
  if (pData.length < _magic.length + _nonceLength + _macLength) {
    return false;
  }
  for (var vIndex = 0; vIndex < _magic.length; vIndex++) {
    if (pData[vIndex] != _magic[vIndex]) {
      return false;
    }
  }

  return true;
}

/// Chiffre [pPlain] en AES-256-GCM avec la clé [pKey] (32 octets) : en-tête, nonce neuf, texte
/// chiffré puis marque d'authenticité.
Future<Uint8List> sealBytes(List<int> pPlain, List<int> pKey, {Random? pRandom}) async {
  final vRandom = pRandom ?? Random.secure();
  final vBox = await AesGcm.with256bits().encrypt(
    pPlain,
    secretKey: SecretKey(pKey),
    nonce: [for (var vIndex = 0; vIndex < _nonceLength; vIndex++) vRandom.nextInt(256)],
  );

  return Uint8List.fromList([..._magic, ...vBox.nonce, ...vBox.cipherText, ...vBox.mac.bytes]);
}

/// Déchiffre un fichier de [sealBytes] ; null quand la clé est mauvaise ou le fichier abîmé.
Future<Uint8List?> openBytes(List<int> pSealed, List<int> pKey) async {
  if (!isSealedBytes(pSealed)) {
    return null;
  }
  try {
    final vBody = pSealed.sublist(_magic.length);
    final vClear = await AesGcm.with256bits().decrypt(
      SecretBox(
        vBody.sublist(_nonceLength, vBody.length - _macLength),
        nonce: vBody.sublist(0, _nonceLength),
        mac: Mac(vBody.sublist(vBody.length - _macLength)),
      ),
      secretKey: SecretKey(pKey),
    );

    return Uint8List.fromList(vClear);
  } on SecretBoxAuthenticationError {
    return null;
  }
}
