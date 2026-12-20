import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement_account.dart';
import 'package:jalon/logic/statement_bank.dart';

void main() {
  group('compte lu sur le relevé', () {
    test('type et numéro après « n° »', () {
      expect(
        detectAccount('RELEVÉ DE COMPTE COURANT N° 00012345678 au 30/11/2026'),
        'Compte courant 00012345678',
      );
      expect(detectAccount('Compte joint n° 0001 2345 678'), 'Compte joint 00012345678');
    });

    test('« n° de compte » et « numéro de compte », avec ou sans type', () {
      expect(detectAccount('N° de compte : 00012345678'), '00012345678');
      expect(detectAccount('Livret A\nNuméro de compte : 98765432101'), 'Livret A 98765432101');
    });

    test('à défaut, le numéro vient de l\'IBAN', () {
      expect(
        detectAccount('Compte chèques\nIBAN FR76 3000 3000 1000 0123 4567 890'),
        'Compte chèques 00012345678',
      );
    });

    test('sans numéro, ni type seul ni texte vide ne donnent de compte', () {
      expect(detectAccount('Compte courant, solde au 30/11/2026'), isNull);
      expect(detectAccount(''), isNull);
      expect(detectAccount('N° de compte : 12'), isNull);
    });

    test('seul le début du texte compte', () {
      expect(detectAccount('${' ' * 7000}N° de compte : 00012345678'), isNull);
    });
  });

  test('CIC Banque Privée est rangé dans CIC même quand le groupe Crédit Mutuel est cité', () {
    expect(
      detectBank('CIC Banque Privée\nCrédit Mutuel Alliance Fédérale\nCrédit Mutuel'),
      StatementBank.cic,
    );
    expect(
      detectBank('Crédit Industriel et Commercial\nCrédit Mutuel\nCrédit Mutuel'),
      StatementBank.cic,
    );
    expect(detectBank('Crédit Mutuel\nCrédit Mutuel'), StatementBank.creditMutuel);
  });
}
