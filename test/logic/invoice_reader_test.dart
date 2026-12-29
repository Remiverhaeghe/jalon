import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/invoice_apply.dart';
import 'package:jalon/logic/invoice_reader.dart';
import 'package:jalon/logic/item.dart';

final vNow = DateTime(2026, 12, 6);

const _facture = '''
Plomberie Exemple
12 rue des Tests
Facture n° 2026-0042
Date : 14/11/2026
Échéance : 14/12/2026
Robinet thermostatique   1 x 89,90
Main d'oeuvre            60,00
Total HT                 124,92
TVA 20 %                 24,98
Total TTC                149,90 €
''';

void main() {
  group('readInvoice', () {
    test('lit le fournisseur, la date de facture et le total TTC', () {
      final vGuess = readInvoice(_facture, vNow);
      expect(vGuess.vendor, 'Plomberie Exemple');
      expect(vGuess.date, DateTime(2026, 11, 14));
      expect(vGuess.amountCents, 14990);
      expect(vGuess.isEmpty, isFalse);
    });

    test('préfère « net à payer » et lit un montant à la ligne suivante', () {
      final vGuess = readInvoice('Garage Modèle\nNet à payer\n1 234,50\nTotal 99,00', vNow);
      expect(vGuess.amountCents, 123450);
    });

    test('lit une date écrite en toutes lettres', () {
      expect(readInvoice('Boutique\nFacture du 3 février 2026', vNow).date, DateTime(2026, 2, 3));
      expect(readInvoice('Boutique\nle 1er août 2025', vNow).date, DateTime(2025, 8, 1));
    });

    test('lit une année sur deux chiffres', () {
      expect(readInvoice('Boutique\nDate 05.03.26', vNow).date, DateTime(2026, 3, 5));
    });

    test("prend l'échéance à défaut d'une autre date, et refuse les dates impossibles", () {
      expect(readInvoice('Boutique\nÉchéance 14/12/2026', vNow).date, DateTime(2026, 12, 14));
      expect(readInvoice('Boutique\nDate 31/02/2026', vNow).date, isNull);
      expect(readInvoice('Boutique\nDate 01/01/2099', vNow).date, isNull);
      expect(readInvoice('Boutique\nDate 01/01/1999', vNow).date, isNull);
    });

    test('sans total nommé, prend le plus grand montant en euros', () {
      final vGuess = readInvoice('Boutique\nPile 3,20 €\nLampe 18,90 €', vNow);
      expect(vGuess.amountCents, 1890);
    });

    test('ignore un nombre sans centimes ou nul', () {
      expect(readInvoice('Boutique\nTotal 0,00', vNow).amountCents, isNull);
      expect(readInvoice('Boutique\nTotal 150', vNow).amountCents, isNull);
    });

    test("saute les lignes d'en-tête qui ne sont pas un nom", () {
      final vGuess = readInvoice(
        'FACTURE\nwww.exemple.test\n75 rue X\nTél 01 02\nAtelier Test',
        vNow,
      );
      expect(vGuess.vendor, 'Atelier Test');
    });

    test('un texte sans rien de lisible donne une lecture vide', () {
      expect(readInvoice('', vNow).isEmpty, isTrue);
      expect(readInvoice('12\n--', vNow).isEmpty, isTrue);
    });
  });

  group('plain', () {
    test('enlève accents et majuscules', () {
      expect(plain('Échéance Œuvre À'), 'echeance oeuvre a');
    });
  });

  group('applyInvoice', () {
    final vGuess = InvoiceGuess(
      date: DateTime(2026, 11, 14),
      amountCents: 14990,
      vendor: 'Plomberie Exemple',
    );

    test("un abonnement prend le montant et la note", () {
      const vItem = JalonItem(
        id: 'a',
        family: DueFamily.subscription,
        name: 'Box',
        amountCents: 100,
      );
      final vNext = applyInvoice(vItem, vGuess);
      expect(vNext.amountCents, 14990);
      expect(vNext.note, 'Plomberie Exemple');
    });

    test("une garantie prend la date d'achat", () {
      const vItem = JalonItem(id: 'g', family: DueFamily.warranty, name: 'Four', note: 'Cuisine');
      final vNext = applyInvoice(vItem, vGuess);
      expect(vNext.purchased, DateTime(2026, 11, 14));
      expect(vNext.note, 'Cuisine\nPlomberie Exemple');
    });

    test('un entretien ajoute un passage daté et chiffré', () {
      const vItem = JalonItem(id: 'e', family: DueFamily.upkeep, name: 'Chaudière');
      final vNext = applyInvoice(vItem, vGuess);
      expect(vNext.history.single.date, DateTime(2026, 11, 14));
      expect(vNext.history.single.costCents, 14990);
    });

    test('ne change rien sans lecture, et ne répète pas le fournisseur', () {
      const vItem = JalonItem(
        id: 'a',
        family: DueFamily.subscription,
        name: 'Box',
        note: 'Plomberie Exemple',
      );
      expect(applyInvoice(vItem, const InvoiceGuess()), same(vItem));
      expect(applyInvoice(vItem, vGuess).note, 'Plomberie Exemple');
      const vWarranty = JalonItem(id: 'g', family: DueFamily.warranty, name: 'Four');
      expect(applyInvoice(vWarranty, const InvoiceGuess(amountCents: 5)).purchased, isNull);
      const vUpkeep = JalonItem(id: 'e', family: DueFamily.upkeep, name: 'Chaudière');
      expect(applyInvoice(vUpkeep, const InvoiceGuess(amountCents: 5)).history, isEmpty);
    });
  });

  test('lit le fournisseur sur la ligne d\'adresse d\'une société étrangère', () {
    const vText = '''
Facture : 100001
Exemple GmbH, Musterstrasse 1, D-10000 Berlin
Client Fictif                       Date :           01/12/2026
1 Rue Exemple                       Numéro de facture :  100001
Pos.  Produit  Quantité  Prix net  Valeur nette
10    A1       1 Pièce   40,00 EUR  40,00 EUR
      Valeur nette totale du poste        40,00 EUR
      Frais de transport                   5,00 EUR
      TVA (20 %)                           9,00 EUR
      Total                               54,00 EUR
''';
    final vGuess = readInvoice(vText, vNow);

    expect(vGuess.vendor, 'Exemple GmbH');
    expect(vGuess.amountCents, 5400);
    expect(vGuess.date, DateTime(2026, 12, 1));
  });
}
