import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Clé qui chiffre les pièces jointes (photos, PDF) : elle ne quitte pas le téléphone.
abstract interface class KeyVault {
  /// Les 32 octets de la clé, créés à la première demande.
  Future<List<int>> key();
}

/// Clé gardée dans le coffre d'Android (Keystore) : elle n'est pas dans le dossier de l'appli, donc
/// ni dans une sauvegarde de ce dossier ni à côté des fichiers qu'elle chiffre.
class SecureKeyVault implements KeyVault {
  const SecureKeyVault();

  static const _name = 'jalon.pieces-jointes';
  static const _storage = FlutterSecureStorage();

  // Les photos des éléments et celles des papiers partagent la même clé : une seule création
  static Future<List<int>>? _pending;

  @override
  Future<List<int>> key() => _pending ??= _load();

  static Future<List<int>> _load() async {
    final vStored = await _storage.read(key: _name);
    if (vStored != null) {
      return base64Decode(vStored);
    }
    final vRandom = Random.secure();
    final rKey = [for (var vIndex = 0; vIndex < 32; vIndex++) vRandom.nextInt(256)];
    await _storage.write(key: _name, value: base64Encode(rKey));

    return rKey;
  }
}

/// Clé en mémoire, pour les tests.
class MemoryKeyVault implements KeyVault {
  MemoryKeyVault([List<int>? pKey]) : _key = pKey ?? List.generate(32, (pIndex) => pIndex);

  final List<int> _key;

  @override
  Future<List<int>> key() async => _key;
}
