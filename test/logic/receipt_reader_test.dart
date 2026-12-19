import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/receipt_reader.dart';
import 'package:jalon/logic/tax_receipts.dart';

void main() {
  final now = DateTime(2026, 12, 19);

  test('un reçu de don : famille, date, montant et association', () {
    final vGuess = readReceipt(
      'Association Les Jardins Fictifs\n'
      'Reçu fiscal au titre des dons\n'
      'Montant du don : 120,50 €\n'
      'Le 12/03/2026',
      now,
    );

    expect(vGuess.kind, ReceiptKind.donation);
    expect(vGuess.cents, 12050);
    expect(vGuess.date, DateTime(2026, 3, 12));
    expect(vGuess.isEmpty, isFalse);
  });

  test('le montant peut être sur la ligne suivante, avec un séparateur de milliers', () {
    final vGuess = readReceipt('Fondation fictive\nSomme versée\n1 250 €', now);

    expect(vGuess.cents, 125000);
    expect(vGuess.kind, ReceiptKind.donation);
  });

  test('emploi à domicile et garde d\'enfant se reconnaissent à leurs mots', () {
    expect(
      readReceipt('Attestation fiscale CESU\nServices à la personne\nTotal 480,00 €', now).kind,
      ReceiptKind.homeHelp,
    );
    expect(
      readReceipt('Crèche fictive\nAttestation de garde d\'enfant de moins de 6 ans', now).kind,
      ReceiptKind.childcare,
    );
  });

  test('sans mot de montant, le total de la facture sert', () {
    expect(readReceipt('Crèche fictive\nTotal TTC 310,00 €', now).cents, 31000);
  });

  test('un texte sans rapport ne donne rien', () {
    expect(readReceipt('', now).isEmpty, isTrue);
    expect(readReceipt('bonjour', now).kind, isNull);
  });
}
