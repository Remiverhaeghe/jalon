import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

/// Nombre de tours de la dérivation de clé : assez pour ralentir qui essaie des mots de passe, assez
/// peu pour que le téléphone réponde en moins d'une seconde.
const defaultIterations = 100000;

Future<SecretKey> _deriveKey(String pSecret, List<int> pSalt, int pIterations) => Pbkdf2(
  macAlgorithm: Hmac.sha256(),
  iterations: pIterations,
  bits: 256,
).deriveKeyFromPassword(password: pSecret, nonce: pSalt);

List<int> _randomBytes(int pLength, Random pRandom) => [
  for (var vIndex = 0; vIndex < pLength; vIndex++) pRandom.nextInt(256),
];

/// Chiffre [pPlain] avec [pPassphrase] : AES-256-GCM, clé dérivée par PBKDF2, sel et nonce neufs.
/// Rend un texte JSON qu'on peut ranger ou partager ; seul [openText] avec le même mot de passe
/// le relit.
Future<String> sealText(
  String pPlain,
  String pPassphrase, {
  int pIterations = defaultIterations,
  Random? pRandom,
}) async {
  final vRandom = pRandom ?? Random.secure();
  final vSalt = _randomBytes(16, vRandom);
  final vKey = await _deriveKey(pPassphrase, vSalt, pIterations);
  final vBox = await AesGcm.with256bits().encrypt(
    utf8.encode(pPlain),
    secretKey: vKey,
    nonce: _randomBytes(12, vRandom),
  );

  return jsonEncode({
    'app': 'jalon',
    'enc': 1,
    'iter': pIterations,
    'salt': base64Encode(vSalt),
    'nonce': base64Encode(vBox.nonce),
    'data': base64Encode(vBox.cipherText),
    'mac': base64Encode(vBox.mac.bytes),
  });
}

/// Vrai quand [pText] est un texte chiffré par [sealText].
bool isSealed(String pText) {
  try {
    final vJson = jsonDecode(pText);

    return vJson is Map<String, Object?> && vJson['app'] == 'jalon' && vJson['enc'] == 1;
  } on FormatException {
    return false;
  }
}

/// Déchiffre un texte de [sealText] ; null quand le mot de passe est faux ou le texte abîmé.
Future<String?> openText(String pSealed, String pPassphrase) async {
  try {
    final vJson = jsonDecode(pSealed);
    if (vJson is! Map<String, Object?> || vJson['enc'] != 1) {
      return null;
    }
    final vIterations = vJson['iter'];
    if (vIterations is! int || vIterations < 1) {
      return null;
    }
    final vKey = await _deriveKey(
      pPassphrase,
      base64Decode(vJson['salt']! as String),
      vIterations,
    );
    final vClear = await AesGcm.with256bits().decrypt(
      SecretBox(
        base64Decode(vJson['data']! as String),
        nonce: base64Decode(vJson['nonce']! as String),
        mac: Mac(base64Decode(vJson['mac']! as String)),
      ),
      secretKey: vKey,
    );

    return utf8.decode(vClear);
  } on SecretBoxAuthenticationError {
    return null;
  } on FormatException {
    return null;
  } on TypeError {
    return null;
  }
}
