import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/recovery_crypto.dart';

void main() {
  group('chiffrement par clé de récupération', () {
    test('ce qu\'on chiffre pour la clé publique se relit avec la clé de récupération', () async {
      final vKeys = await newRecoveryKeys();
      final vSealed = await encryptForRecovery('{"items":[]} accents é€', vKeys.publicKey);

      expect(isRecoveryEncrypted(vSealed), isTrue);
      expect(vSealed, isNot(contains('accents')));
      expect(await decryptWithRecovery(vSealed, vKeys.recovery), '{"items":[]} accents é€');
    });

    test('la clé publique se retrouve depuis la clé de récupération', () async {
      final vKeys = await newRecoveryKeys();

      expect(await publicKeyOf(vKeys.recovery), vKeys.publicKey);
      expect(await publicKeyOf('trop court'), isNull);
      expect(await publicKeyOf(base64Url.encode(List.filled(5, 1))), isNull);
    });

    test('une autre clé, un fichier modifié ou illisible ne donnent rien', () async {
      final vKeys = await newRecoveryKeys();
      final vOther = await newRecoveryKeys();
      final vSealed = await encryptForRecovery('secret', vKeys.publicKey);
      final vTampered = vSealed.replaceFirst('"data":"', '"data":"AA');

      expect(await decryptWithRecovery(vSealed, vOther.recovery), isNull);
      expect(await decryptWithRecovery(vTampered, vKeys.recovery), isNull);
      expect(await decryptWithRecovery('pas du json', vKeys.recovery), isNull);
      expect(await decryptWithRecovery(vSealed, 'clé fausse'), isNull);
      expect(await decryptWithRecovery('{"format":"autre"}', vKeys.recovery), isNull);
    });

    test('deux chiffrements du même texte diffèrent (clé éphémère)', () async {
      final vKeys = await newRecoveryKeys();

      expect(
        await encryptForRecovery('même texte', vKeys.publicKey),
        isNot(await encryptForRecovery('même texte', vKeys.publicKey)),
      );
    });

    test('une clé publique illisible est refusée', () async {
      await expectLater(encryptForRecovery('x', 'pas une clé'), throwsArgumentError);
    });

    test('la clé se lit par groupes de huit caractères', () {
      expect(recoveryKeyForReading('abcdefghijklmnopq'), 'abcdefgh ijklmnop q');
    });

    test('un texte quelconque n\'est pas une enveloppe', () {
      expect(isRecoveryEncrypted('bonjour'), isFalse);
      expect(isRecoveryEncrypted('{"format":"autre"}'), isFalse);
    });
  });
}
