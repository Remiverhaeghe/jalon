import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement_flat.dart';
import 'package:jalon/logic/statement_shape.dart';

const _header = 'Date Date Libellé Débit Crédit';

String statementText(List<String> pRows) => [_header, ...pRows].join('\n');

void main() {
  test(
    'les opérations à une seule espace avant le montant sont lues, le sens vient du libellé',
    () {
      final vRead = parseFlatStatement(
        statementText([
          'SOLDE PRÉCÉDENT AU 30/11/2026 1.000,00',
          '02/12/2026 02/12/2026 PAIEMENT CB1234 02/12 BOULANGERIE PARIS 5,99',
          '03/12/2026 03/12/2026 VIREMENT SEPA RECU EMPLOYEUR 1.500,00',
          '05/12/2026 05/12/2026 PRLV SEPA ABONNEMENT 12,00',
          'NOUVEAU SOLDE AU 31/12/2026 2.482,01',
        ]),
      );

      expect(vRead.statement.lines.map((v) => v.cents), [-599, 150000, -1200]);
      expect(vRead.statement.lines.first.date, DateTime(2026, 12, 2));
      expect(vRead.checked, 1);
      expect(vRead.failed, 0);
      expect(vRead.corrected, 0);
    },
  );

  test('une opération au sens mal deviné est retournée quand les soldes l\'exigent', () {
    final vRead = parseFlatStatement(
      statementText([
        'SOLDE PRÉCÉDENT AU 30/11/2026 1.000,00',
        '02/12/2026 02/12/2026 PAIEMENT CB1234 02/12 BOULANGERIE PARIS 5,99',
        '03/12/2026 03/12/2026 VIR INSTANTANE MARC 200,00',
        'NOUVEAU SOLDE AU 31/12/2026 1.194,01',
      ]),
    );

    expect(vRead.statement.lines.map((v) => v.cents), [-599, 20000]);
    expect(vRead.checked, 1);
    expect(vRead.corrected, 1);
  });

  test('deux opérations retournées d\'un coup', () {
    final vRead = parseFlatStatement(
      statementText([
        'SOLDE PRÉCÉDENT AU 30/11/2026 100,00',
        '02/12/2026 02/12/2026 VIR INSTANTANE A 10,00',
        '03/12/2026 03/12/2026 VIR INSTANTANE B 20,00',
        '04/12/2026 04/12/2026 PRLV SEPA C 5,00',
        'NOUVEAU SOLDE AU 31/12/2026 125,00',
      ]),
    );

    expect(vRead.statement.lines.map((v) => v.cents), [1000, 2000, -500]);
    expect(vRead.corrected, 2);
  });

  test('une somme qui ne tombe juste d\'aucune façon est comptée comme fausse', () {
    final vRead = parseFlatStatement(
      statementText([
        'SOLDE PRÉCÉDENT AU 30/11/2026 100,00',
        '02/12/2026 02/12/2026 PRLV SEPA A 10,00',
        'NOUVEAU SOLDE AU 31/12/2026 7,00',
      ]),
    );

    expect(vRead.statement.lines, hasLength(1));
    expect(vRead.failed, 1);
    expect(vRead.checked, 0);
  });

  test('titres, lignes sans montant et relevé sans solde', () {
    final vRead = parseFlatStatement(
      statementText([
        '02/12/2026 02/12/2026 ACHAT 10 TITRES 1.234,50',
        '03/12/2026 03/12/2026 VIREMENT SEPA 123456789',
        '04/12/2026 04/12/2026 PAIEMENT CB 12 3,45',
      ]),
    );

    expect(vRead.statement.skipped, 1);
    expect(vRead.statement.lines.single.cents, -345);
    expect(vRead.checked + vRead.failed, 0);
  });

  test('les en-têtes et soldes gardent leur forme, sans contenu', () {
    final vShapes = statementHeadShapes(
      '$_header\nSOLDE PRÉCÉDENT AU 30/11/2026 1.000,00\nNOUVEAU SOLDE AU 31/12/2026 2.000,00\n'
      'SOLDE PRÉCÉDENT AU 30/11/2026 1.000,00\nPAIEMENT CB 5,00',
    );

    expect(vShapes, ['en-tête : a a a a a', 'en-tête : a a a 99/99/9999 9.999,99']);
  });
  test('une opération dont le montant vient seul sur la ligne suivante est lue', () {
    final vRead = parseFlatStatement(
      statementText([
        'SOLDE PRECEDENT AU 30/11/2026 - 100,00',
        '02/12/2026 02/12/2026 PAIEMENT CB1234 02/12 BOULANGERIE PARIS 5,99',
        '03/12/2026 03/12/2026 VIR SEPA RECU EMPLOYEUR',
        'DE: EMPLOYEUR FICTIF',
        '1 500,00',
        '05/12/2026 05/12/2026 PRLV SEPA ABONNEMENT',
        '12,00',
        '*** NOUVEAU SOLDE AU 31/12/2026 + 1 382,01 ***',
      ]),
    );

    expect(vRead.statement.lines.map((v) => v.cents), [-599, 150000, -1200]);
    expect(vRead.checked, 1);
    expect(vRead.failed, 0);
    expect(vRead.unread, isEmpty);
  });

  test('une opération sans montant jamais trouvé est signalée par sa forme, sans contenu', () {
    final vRead = parseFlatStatement(
      statementText([
        '02/12/2026 02/12/2026 PAIEMENT SANS MONTANT',
        '03/12/2026 03/12/2026 PAIEMENT CB1234 BOULANGERIE 5,99',
        '04/12/2026 04/12/2026 AUTRE SANS MONTANT',
      ]),
    );

    expect(vRead.statement.lines, hasLength(1));
    expect(vRead.unread, ['a a a']);
  });

  test(
    'un montant seul sans opération en attente est ignoré, une opération sur titres écartée',
    () {
      final vRead = parseFlatStatement(
        statementText(['12,00', '02/12/2026 02/12/2026 ACHAT TITRES FICTIFS', '300,00']),
      );

      expect(vRead.statement.lines, isEmpty);
      expect(vRead.statement.skipped, 1);
    },
  );

  test('une opération ouverte se termine sur la ligne suivante, montant collé au dernier mot', () {
    final vRead = parseFlatStatement(
      statementText([
        'ANCIEN SOLDE AU 30/11/20261.000,00',
        '02/12/2026 02/12/2026 PAIEMENT PAR CARTE',
        'X1234 02/12 BOULANGERIE PARIS12,50',
        '03/12/2026 03/12/2026 PRLV SEPA ABONNEMENT',
        '12,00',
        '04/12/2026 04/12/2026 PAIEMENT PAR CARTE',
        'NOUVEAU SOLDE AU 31/12/2026 975,50',
      ]),
    );

    expect(vRead.statement.lines.map((v) => v.cents), [-1250, -1200]);
    expect(vRead.statement.lines.first.label, contains('BOULANGERIE PARIS'));
    expect(vRead.checked, 1);
    expect(vRead.failed, 0);
    expect(vRead.unread, hasLength(1));
  });

  test('une opération dont le montant est collé au dernier mot, sur la même ligne, est lue', () {
    final vRead = parseFlatStatement(
      statementText([
        'ANCIEN SOLDE AU 30/11/20261.000,00',
        '02/12/2026 02/12/2026 PAIEMENT CB1234 02/12 BOULANGERIE PARIS12,50',
        '03/12/2026 03/12/2026 PRLV SEPA ABONNEMENT 12,00',
        'NOUVEAU SOLDE AU 31/12/2026 975,50',
      ]),
    );

    expect(vRead.statement.lines.map((v) => v.cents), [-1250, -1200]);
    expect(vRead.statement.lines.first.label, endsWith('PARIS'));
    expect(vRead.checked, 1);
    expect(vRead.failed, 0);
    expect(vRead.unread, isEmpty);
  });
}
