import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement_bank.dart';
import 'package:jalon/logic/statement_read.dart';

String _flat(List<String> pRows) =>
    ['Banque Fictive', 'Date Date Libellé Débit Crédit', ...pRows].join('\n');

void main() {
  group('banque reconnue', () {
    test('par son nom, sans tenir compte des accents ni de la casse', () {
      expect(detectBank('Votre relevé CRÉDIT AGRICOLE Sud'), StatementBank.creditAgricole);
      expect(detectBank('boursorama banque - relevé'), StatementBank.boursorama);
      expect(detectBank("Caisse d'Epargne Île-de-France"), StatementBank.caisseEpargne);
      expect(detectBank('BIC : BNPAFRPP'), StatementBank.bnpParibas);
    });

    test('la plus citée l\'emporte, et sans repère la banque est inconnue', () {
      expect(
        detectBank('Société Générale ... LCL ... Société Générale'),
        StatementBank.societeGenerale,
      );
      expect(detectBank('Banque Fictive'), StatementBank.unknown);
      expect(detectBank(''), StatementBank.unknown);
      expect(StatementBank.n26.id, 'n26');
    });

    test('seul le début du texte compte', () {
      expect(detectBank('${' ' * 7000}Revolut'), StatementBank.unknown);
    });
  });

  group('lecture retenue', () {
    test('un texte sans colonnes est lu à plat, banque inconnue comprise', () {
      final vRead = readPdfStatement(
        _flat([
          'SOLDE PRÉCÉDENT AU 30/11/2026 100,00',
          '02/12/2026 02/12/2026 PAIEMENT CB 5,00',
          'NOUVEAU SOLDE AU 31/12/2026 95,00',
        ]),
      );

      expect(vRead.reader, StatementReader.flat);
      expect(vRead.bank, StatementBank.unknown);
      expect(vRead.statement.lines.single.cents, -500);
      expect(vRead.checked, 1);
    });

    test('un texte en colonnes garde la lecture en mise en page', () {
      final vHeader = '${' ' * 60}Débit EUROS${' ' * 15}Crédit EUROS';
      final vRead = readPdfStatement(
        [
          vHeader,
          '${' ' * 40}SOLDE CREDITEUR AU 30/11/2026${' ' * 20}100,00',
          '02/12/2026 02/12/2026 PRLV SEPA ABONNEMENT${' ' * 20}5,00',
          '${' ' * 40}SOLDE CREDITEUR AU 31/12/2026${' ' * 20}95,00',
        ].join('\n'),
      );

      expect(vRead.reader, StatementReader.layout);
      expect(vRead.statement.lines.single.cents, -500);
    });

    test('un texte vide ne donne aucune opération', () {
      final vRead = readPdfStatement('rien');

      expect(vRead.statement.lines, isEmpty);
      expect(vRead.checked, 0);
    });
  });
  test('un relevé Société Générale à plat, montants sur la ligne suivante, est lu et contrôlé', () {
    final vRead = readPdfStatement(
      [
        'Société Générale',
        'Date Date Nature de l\'opération Débit Crédit',
        'SOLDE PRECEDENT AU 30/11/2026 - 100,00',
        '02/12/2026 02/12/2026 PAIEMENT CB1234 02/12 BOULANGERIE 5,99',
        '03/12/2026 03/12/2026 VIR SEPA RECU EMPLOYEUR',
        '1 500,00',
        '*** NOUVEAU SOLDE AU 31/12/2026 + 1 394,01 ***',
      ].join('\n'),
    );

    expect(vRead.bank, StatementBank.societeGenerale);
    expect(vRead.reader, StatementReader.flat);
    expect(vRead.statement.lines.map((v) => v.cents), [-599, 150000]);
    expect(vRead.checked, 1);
    expect(vRead.failed, 0);
    expect(vRead.unread, isEmpty);
  });
}
