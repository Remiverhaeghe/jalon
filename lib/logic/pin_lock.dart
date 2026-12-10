import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

import 'secret_box.dart';

/// Code d'ouverture : on ne garde jamais le code, seulement son empreinte salée (PBKDF2).
class PinHash {
  const PinHash({required this.salt, required this.hash, required this.iterations});

  final String salt;
  final String hash;
  final int iterations;

  Map<String, Object?> toJson() => {'salt': salt, 'hash': hash, 'iter': iterations};

  static PinHash? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vSalt = pJson['salt'];
    final vHash = pJson['hash'];
    final vIterations = pJson['iter'];
    if (vSalt is! String || vHash is! String || vIterations is! int || vIterations < 1) {
      return null;
    }

    return PinHash(salt: vSalt, hash: vHash, iterations: vIterations);
  }
}

/// Un code a de 4 à 8 chiffres.
bool isValidPin(String pPin) => RegExp(r'^\d{4,8}$').hasMatch(pPin);

Future<String> _hash(String pPin, List<int> pSalt, int pIterations) async {
  final vKey = await Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: pIterations,
    bits: 256,
  ).deriveKeyFromPassword(password: pPin, nonce: pSalt);

  return base64Encode(await vKey.extractBytes());
}

Future<PinHash> hashPin(String pPin, {int pIterations = defaultIterations, Random? pRandom}) async {
  final vRandom = pRandom ?? Random.secure();
  final vSalt = [for (var vIndex = 0; vIndex < 16; vIndex++) vRandom.nextInt(256)];

  return PinHash(
    salt: base64Encode(vSalt),
    hash: await _hash(pPin, vSalt, pIterations),
    iterations: pIterations,
  );
}

Future<bool> verifyPin(PinHash pStored, String pPin) async {
  final vHash = await _hash(pPin, base64Decode(pStored.salt), pStored.iterations);

  return vHash == pStored.hash;
}

/// Attente imposée après des essais ratés : aucune jusqu'à 4 échecs, puis 30 s, doublées à chaque
/// échec, au plus 15 minutes.
Duration lockoutAfter(int pFailures) {
  if (pFailures < 5) {
    return Duration.zero;
  }
  final vSeconds = 30 * (1 << min(pFailures - 5, 5));

  return Duration(seconds: min(vSeconds, 900));
}
