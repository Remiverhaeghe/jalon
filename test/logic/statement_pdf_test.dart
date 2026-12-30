import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement_categories.dart';
import 'package:jalon/logic/statement_pdf.dart';

const _debitEnd = 199;
const _creditEnd = 214;

String _header() => '${' ' * 184}Débit EUROS${' ' * 15}Crédit EUROS';

String _row(String pDate, String pLabel, String pAmount, {bool pCredit = false}) => [
  '${' ' * 47}$pDate $pDate $pLabel'.padRight((pCredit ? _creditEnd : _debitEnd) - pAmount.length),
  pAmount,
].join();

String _detail(String pText) => '${' ' * 69}$pText';

void main() {
  balanceTests();
  plainHeaderTests();
  final vPage = [
    'RELEVE ET INFORMATIONS BANCAIRES',
    _header(),
    '',
    '${' ' * 87}SOLDE CREDITEUR AU 31/10/2026${' ' * 40}1.000,00',
    '',
    _row('03/11/2026', 'PAIEMENT CB 0001 LILLE', '12,50'),
    _detail('EPICERIE TEST      CARTE 0001'),
    _row('05/11/2026', 'PRLV SEPA STREAMING TEST', '13,49'),
    _row('05/11/2026', 'VIREMENT SALAIRE TEST', '2.100,00', pCredit: true),
    _detail('VIREMENT SALAIRE TEST'),
    _row('08/11/2026', 'RETRAIT DAB 0002 LILLE', '50,00'),
    _detail('CARTE **0002'),
    _row('09/11/2026', 'ACHAT 5 SOCIETE TEST', '300,00'),
    '',
    '${' ' * 40}Réf : 001${' ' * 30}SOLDE CREDITEUR AU 30/11/2026${' ' * 40}3.000,00',
    '${' ' * 40}Pour information, vos opérations passent encore sur vos anciennes coordonnées',
  ].join('\n');

  group('relevé PDF', () {
    final vImport = parseLayoutStatement(vPage);

    test('débits et crédits selon la colonne du montant', () {
      expect(vImport.lines.map((pLine) => pLine.cents).toList(), [-1250, -1349, 210000, -5000]);
    });

    test('un paiement par carte prend le nom du commerçant', () {
      expect(vImport.lines[0].label, 'EPICERIE TEST');
      expect(vImport.lines[1].label, 'PRLV SEPA STREAMING TEST');
      expect(vImport.lines[3].label, 'RETRAIT DAB 0002 LILLE');
    });

    test('les titres sont écartés et comptés, pas les soldes', () {
      expect(vImport.skipped, 1);
      expect(vImport.lines.length, 4);
    });

    test('les dates sont lues', () {
      expect(vImport.lines.first.date, DateTime(2026, 11, 3));
    });

    test('les familles se déduisent des libellés', () {
      expect(categorize(vImport.lines[0].label, vImport.lines[0].cents), StatementCategory.other);
      expect(categorize(vImport.lines[2].label, vImport.lines[2].cents), StatementCategory.income);
      expect(categorize(vImport.lines[3].label, vImport.lines[3].cents), StatementCategory.cash);
    });
  });

  test('sans en-tête de colonnes, rien n\'est deviné', () {
    final vImport = parseLayoutStatement(_row('03/11/2026', 'PRLV SEPA TEST', '10,00'));

    expect(vImport.lines, isEmpty);
    expect(vImport.skipped, 1);
  });

  test('une opération avant le premier en-tête se lit avec ses colonnes et le contrôle tient', () {
    final vText = [
      _row('01/11/2026', 'PRLV SEPA TEST', '10,00'),
      _header(),
      '${' ' * 87}SOLDE CREDITEUR AU 31/10/2026${' ' * 40}100,00',
      _row('03/11/2026', 'VIR TEST', '5,00', pCredit: true),
      '${' ' * 87}SOLDE CREDITEUR AU 30/11/2026${' ' * 40}95,00',
    ].join('\n');
    final vImport = parseLayoutStatement(vText);

    expect(vImport.skipped, 0);
    expect(vImport.lines.map((pLine) => pLine.cents).toList(), [-1000, 500]);
  });

  test('plusieurs pages : l\'en-tête de chaque page compte', () {
    final vShifted = [
      '${' ' * 180}Débit EUROS${' ' * 15}Crédit EUROS',
      _row('04/11/2026', 'VIR TEST', '5,00', pCredit: true).replaceFirst(' ' * 4, ''),
    ].join('\n');
    final vImport = parseLayoutStatement('$vPage\n$vShifted');

    expect(vImport.lines.length, 5);
    expect(vImport.lines.last.cents, 500);
  });

  test('texte vide', () {
    expect(parseLayoutStatement('').lines, isEmpty);
  });
}

String _balanceLine(String pKind, String pDate, String pAmount) =>
    ['${' ' * 80}SOLDE $pKind AU $pDate'.padRight(_creditEnd - pAmount.length), pAmount].join();

void balanceTests() {
  group('contrôle des soldes', () {
    String page(String pClosing, {String pExtra = ''}) => [
      _header(),
      _balanceLine('CREDITEUR', '31/10/2026', '1.000,00'),
      _row('03/11/2026', 'PRLV SEPA TEST', '12,50'),
      _row('05/11/2026', 'VIREMENT SALAIRE TEST', '2.100,00', pCredit: true),
      if (pExtra.isNotEmpty) pExtra,
      _balanceLine('CREDITEUR', '30/11/2026', pClosing),
    ].join('\n');

    test('les opérations expliquent le solde', () {
      final vCheck = checkLayoutBalances(page('3.087,50'));

      expect(vCheck.checked, 1);
      expect(vCheck.failed, 0);
      expect(vCheck.ok, isTrue);
    });

    test('« solde précédent » et « nouveau solde » sont reconnus', () {
      String named(String pLabel, String pAmount) =>
          ['${' ' * 80}$pLabel'.padRight(_creditEnd - pAmount.length), pAmount].join();
      String build(String pClosing) => [
        _header(),
        named('SOLDE PRÉCÉDENT AU 31/10/2026', '1 000,00'),
        _row('03/11/2026', 'PRLV SEPA TEST', '12,50'),
        _row('05/11/2026', 'VIREMENT SALAIRE TEST', '2.100,00', pCredit: true),
        named('NOUVEAU SOLDE AU 30/11/2026', pClosing),
      ].join('\n');

      expect(checkLayoutBalances(build('3 087,50')).ok, isTrue);
      expect(checkLayoutBalances(build('3 000,00')).failed, 1);
    });

    test('un nouveau solde suivi de D est négatif', () {
      final vText = [
        _header(),
        ['${' ' * 80}SOLDE PRÉCÉDENT'.padRight(_creditEnd - 9), '50,00 D'].join(),
        _row('03/11/2026', 'PRLV SEPA TEST', '12,50'),
        ['${' ' * 80}NOUVEAU SOLDE'.padRight(_creditEnd - 9), '62,50 D'].join(),
      ].join('\n');
      final vCheck = checkLayoutBalances(vText);

      expect(vCheck.checked, 1);
      expect(vCheck.ok, isTrue);
    });

    test('un écart est signalé', () {
      final vCheck = checkLayoutBalances(page('3.000,00'));

      expect(vCheck.failed, 1);
      expect(vCheck.ok, isFalse);
    });

    test('le journal dit la forme de l\'écart, sans montant', () {
      expect(checkLayoutBalances(page('3.100,00')).hints.single, contains('en trop (rang 1)'));
      expect(checkLayoutBalances(page('3.112,50')).hints.single, contains('double'));
      expect(checkLayoutBalances(page('3.000,00')).hints.single, contains('sans lien'));
      expect(checkLayoutBalances(page('3.087,50')).hints, isEmpty);
      expect(checkLayoutBalances(page('3.000,00')).hints.single, contains('2 opérations'));
    });

    test('le journal compte les lignes datées non lues et à deux montants', () {
      final vHints = checkLayoutBalances(
        page(
          '3.000,00',
          pExtra: [
            '07/11/2026 07/11/2026 LIGNE SANS MONTANT FINAL',
            _row('08/11/2026', 'REGLEMENT DEVISE TEST 12,00', '11,00'),
          ].join('\n'),
        ),
      ).hints;

      expect(vHints.single, contains('1 lignes datées non lues'));
      expect(vHints.single, contains('1 lignes à deux montants'));
    });

    test('les opérations sur titres rendent l\'intervalle incertain', () {
      final vCheck = checkLayoutBalances(
        page('3.087,50', pExtra: _row('06/11/2026', 'ACHAT 5 SOCIETE TEST', '300,00')),
      );

      expect(vCheck.unknown, 1);
      expect(vCheck.checked, 0);
      expect(vCheck.ok, isFalse);
    });

    test('un autre compte sans opération est ignoré, le solde débiteur est négatif', () {
      final vText = [
        page('3.087,50'),
        _balanceLine('DEBITEUR', '30/11/2026', '40,00'),
        _balanceLine('CREDITEUR', '31/12/2026', '10,00'),
      ].join('\n');
      final vCheck = checkLayoutBalances(vText);

      expect(vCheck.checked, 1);
      expect(vCheck.failed, 0);
    });
  });
}

void plainHeaderTests() {
  group('relevé PDF avec en-tête Débit / Crédit', () {
    final vHeader = 'Date Valeur Nature de l\'opération${' ' * 40}Débit${' ' * 8}Crédit';
    String row(String pLabel, String pAmount, {bool pCredit = false}) {
      final vEnd = pCredit ? 92 : 78;

      return '01/11/2026 01/11/2026 $pLabel'.padRight(vEnd - pAmount.length) + pAmount;
    }

    final vText = [
      vHeader,
      row('PRLV SEPA TEST', '9,99'),
      row('VIR TEST', '1 200,00', pCredit: true),
    ].join('\n');

    test('l\'en-tête est reconnu avec ou sans EUROS', () {
      expect(isLayoutStatement(vText), isTrue);
      expect(isLayoutStatement('Débit EUROS   Crédit EUROS'), isTrue);
      expect(isLayoutStatement('01/11/2026 01/11/2026 Débit Crédit'), isFalse);
      expect(isLayoutStatement('Débit seul'), isFalse);
    });

    test('débits et crédits selon la colonne', () {
      final vImport = parseLayoutStatement(vText);
      expect(vImport.lines.map((pLine) => pLine.cents).toList(), [-999, 120000]);
    });
  });
}
