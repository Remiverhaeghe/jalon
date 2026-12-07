import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/pin_lock.dart';
import 'package:jalon/logic/secret_box.dart';

void main() {
  group('texte chiffré', () {
    test('ce qu\'on chiffre se relit avec le bon mot de passe', () async {
      final vSealed = await sealText(
        '{"items":[]} accents é€',
        'mot de passe test',
        pIterations: 1000,
      );

      expect(isSealed(vSealed), isTrue);
      expect(vSealed, isNot(contains('accents')));
      expect(await openText(vSealed, 'mot de passe test'), '{"items":[]} accents é€');
    });

    test('un mauvais mot de passe ne donne rien', () async {
      final vSealed = await sealText('secret', 'bon mot de passe', pIterations: 1000);

      expect(await openText(vSealed, 'autre mot de passe'), isNull);
    });

    test('un contenu modifié est refusé', () async {
      final vSealed = await sealText('secret', 'mot de passe test', pIterations: 1000);
      final vTampered = vSealed.replaceFirst('"data":"', '"data":"AA');

      expect(await openText(vTampered, 'mot de passe test'), isNull);
    });

    test('deux chiffrements du même texte ne se ressemblent pas', () async {
      final vA = await sealText('secret', 'mot de passe test', pIterations: 1000);
      final vB = await sealText('secret', 'mot de passe test', pIterations: 1000);

      expect(vA, isNot(vB));
    });

    test('un texte qui n\'est pas chiffré est reconnu et refusé', () async {
      expect(isSealed('pas du json'), isFalse);
      expect(isSealed('{"app":"jalon","v":1}'), isFalse);
      expect(isSealed('[]'), isFalse);
      expect(await openText('pas du json', 'x'), isNull);
      expect(await openText('{"enc":1,"iter":0}', 'x'), isNull);
      expect(await openText('{"enc":1,"iter":10}', 'x'), isNull);
      expect(await openText('[]', 'x'), isNull);
    });

    test('un hasard imposé donne un résultat reproductible pour le sel', () async {
      final vA = await sealText(
        'secret',
        'mot de passe test',
        pIterations: 1000,
        pRandom: Random(7),
      );
      final vB = await sealText(
        'secret',
        'mot de passe test',
        pIterations: 1000,
        pRandom: Random(7),
      );

      expect(vA, vB);
    });
  });

  group('code d\'ouverture', () {
    test('un code de 4 à 8 chiffres est valide, le reste non', () {
      expect(isValidPin('1234'), isTrue);
      expect(isValidPin('12345678'), isTrue);
      expect(isValidPin('123'), isFalse);
      expect(isValidPin('123456789'), isFalse);
      expect(isValidPin('12a4'), isFalse);
      expect(isValidPin(''), isFalse);
    });

    test('l\'empreinte vérifie le bon code et refuse les autres', () async {
      final vHash = await hashPin('4821', pIterations: 1000);

      expect(await verifyPin(vHash, '4821'), isTrue);
      expect(await verifyPin(vHash, '4822'), isFalse);
      expect(vHash.hash, isNot(contains('4821')));
    });

    test('l\'empreinte se range et se relit', () async {
      final vHash = await hashPin('4821', pIterations: 1000);
      final vBack = PinHash.fromJson(vHash.toJson());

      expect(await verifyPin(vBack!, '4821'), isTrue);
      expect(PinHash.fromJson('x'), isNull);
      expect(PinHash.fromJson({'salt': 's', 'hash': 'h', 'iter': 0}), isNull);
      expect(PinHash.fromJson({'salt': 1}), isNull);
    });

    test('l\'attente démarre au cinquième échec et double jusqu\'à quinze minutes', () {
      expect(lockoutAfter(0), Duration.zero);
      expect(lockoutAfter(4), Duration.zero);
      expect(lockoutAfter(5), const Duration(seconds: 30));
      expect(lockoutAfter(6), const Duration(seconds: 60));
      expect(lockoutAfter(7), const Duration(seconds: 120));
      expect(lockoutAfter(10), const Duration(seconds: 900));
      expect(lockoutAfter(50), const Duration(seconds: 900));
    });
  });
}
