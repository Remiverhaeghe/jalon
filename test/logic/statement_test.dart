import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement.dart';

void main() {
  group('montants', () {
    test('formats français et anglais', () {
      expect(parseSignedCents('-38,40'), -3840);
      expect(parseSignedCents('1 138,44'), 113844);
      expect(parseSignedCents('1.234,56'), 123456);
      expect(parseSignedCents('1,234.56'), 123456);
      expect(parseSignedCents('12.5'), 1250);
      expect(parseSignedCents('(12,50)'), -1250);
      expect(parseSignedCents('+7'), 700);
      expect(parseSignedCents('1.234'), 123400);
      expect(parseSignedCents('45 €'), 4500);
      expect(parseSignedCents(',50'), 50);
    });

    test('ce qui n\'est pas un montant', () {
      expect(parseSignedCents(''), isNull);
      expect(parseSignedCents('abc'), isNull);
      expect(parseSignedCents('12,5x'), isNull);
    });
  });

  group('dates', () {
    test('jour français, année courte et ISO', () {
      expect(parseStatementDate('14/12/2026'), DateTime(2026, 12, 14));
      expect(parseStatementDate('14-12-26'), DateTime(2026, 12, 14));
      expect(parseStatementDate('14.12.2026'), DateTime(2026, 12, 14));
      expect(parseStatementDate('2026-12-14'), DateTime(2026, 12, 14));
    });

    test('jour impossible ou texte', () {
      expect(parseStatementDate('31/02/2026'), isNull);
      expect(parseStatementDate('hier'), isNull);
      expect(parseStatementDate('14/12/20261'), isNull);
    });
  });

  group('clé de commerçant', () {
    test('enlève les mots de banque et les numéros', () {
      expect(merchantKey('PRLV SEPA Streaming Plus 12/11'), 'streaming plus');
      expect(merchantKey('CARTE 1234 Boulangerie du Coin'), 'boulangerie coin');
      expect(merchantKey('12 34'), '');
    });

    test('normalise accents et casse', () {
      expect(normalizeLabel('Électricité & Gaz'), 'electricite gaz');
    });
  });

  group('lecture CSV', () {
    test('en-tête, point-virgule et montant unique', () {
      const vText =
          'Date;Libellé;Montant\n'
          '03/11/2026;PRLV SEPA Fibre Test;-29,99\n'
          '05/11/2026;VIR Salaire Entreprise Test;2 100,00\n';
      final vImport = parseStatementCsv(vText);

      expect(vImport.lines.length, 2);
      expect(vImport.lines[0].cents, -2999);
      expect(vImport.lines[0].date, DateTime(2026, 11, 3));
      expect(vImport.lines[1].cents, 210000);
      expect(vImport.skipped, 0);
    });

    test('débit et crédit séparés, date de valeur ignorée, BOM et guillemets', () {
      const vText =
          '﻿Date opération;Date valeur;Libellé;Débit;Crédit\r\n'
          '03/11/2026;04/11/2026;"CB ""Café"", Test";4,50;\r\n'
          '05/11/2026;05/11/2026;Remboursement test;;12,00\r\n';
      final vImport = parseStatementCsv(vText);

      expect(vImport.lines.length, 2);
      expect(vImport.lines[0].label, 'CB "Café", Test');
      expect(vImport.lines[0].cents, -450);
      expect(vImport.lines[0].date, DateTime(2026, 11, 3));
      expect(vImport.lines[1].cents, 1200);
    });

    test('séparateur virgule et lignes écartées', () {
      const vText =
          'date,label,amount\n'
          '2026-11-03,Loyer test,"-650.00"\n'
          'pas une date,Ligne cassée,-1.00\n'
          '2026-11-04,,-3.00\n';
      final vImport = parseStatementCsv(vText);

      expect(vImport.lines.length, 1);
      expect(vImport.lines.single.cents, -65000);
      expect(vImport.skipped, 2);
    });

    test('sans en-tête : date, libellé, montant', () {
      final vImport = parseStatementCsv('03/11/2026;Essai test;-5,00\n');

      expect(vImport.lines.single.cents, -500);
    });

    test('texte vide', () {
      expect(parseStatementCsv('').lines, isEmpty);
    });
  });

  group('JSON', () {
    test('aller-retour', () {
      final vLine = StatementLine(date: DateTime(2026, 11, 3), label: 'Essai', cents: -500);
      final vBack = StatementLine.fromJson(vLine.toJson());

      expect(vBack?.label, 'Essai');
      expect(vBack?.cents, -500);
      expect(vBack?.date, DateTime(2026, 11, 3));
      expect(StatementLine.fromJson({'date': 'x'}), isNull);
      expect(StatementLine.fromJson(3), isNull);
    });
  });
}
