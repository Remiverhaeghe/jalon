import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/energy_cheque_reader.dart';

void main() {
  test('le montant annoncé se lit, avec ou sans centimes', () {
    const vLetter = "Pour votre foyer, son montant s'élève à 194 euros.";

    expect(readEnergyCheque(vLetter)?.amountCents, 19400);
    expect(readEnergyCheque('Son montant s’élève à 1 050,50 €')?.amountCents, 105050);
  });

  test('sans la phrase, ou avec un montant hors plage, rien n\'est lu', () {
    expect(readEnergyCheque('Votre chèque énergie arrive bientôt'), isNull);
    expect(readEnergyCheque("Son montant s'élève à 0 euros"), isNull);
    expect(readEnergyCheque("Son montant s'élève à 5 000 euros"), isNull);
  });
}
