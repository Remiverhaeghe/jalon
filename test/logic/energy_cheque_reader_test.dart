import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/energy_cheque_reader.dart';

void main() {
  test('le montant annoncé se lit, avec ou sans centimes', () {
    const vLetter = "Pour votre foyer, son montant s'élève à 194 euros.";

    expect(readEnergyCheque(vLetter)?.amountCents, 19400);
    expect(readEnergyCheque('Son montant s’élève à 950,50 €')?.amountCents, 95050);
  });

  test('d\'autres tournures du montant se lisent aussi', () {
    const vLetter = "Un chèque d'un montant de 150 euros vous est adressé";

    expect(readEnergyCheque(vLetter)?.amountCents, 15000);
    expect(readEnergyCheque('Montant du chèque : montant total : 87,50 €')?.amountCents, 8750);
  });

  test('sans la phrase, ou avec un montant hors plage, rien n\'est lu', () {
    expect(readEnergyCheque('Votre chèque énergie arrive bientôt'), isNull);
    expect(readEnergyCheque("Son montant s'élève à 0 euros"), isNull);
    expect(readEnergyCheque("Son montant s'élève à 5 000 euros"), isNull);
  });

  test('la date limite écrite se lit, en toutes lettres ou en chiffres', () {
    const vBase = "Son montant s'élève à 100 euros. ";

    expect(
      readEnergyCheque('$vBaseÀ utiliser jusqu\'au 31 mars 2027.')?.deadline,
      DateTime(2027, 3, 31),
    );
    expect(readEnergyCheque('${vBase}Date limite : 15/04/2027')?.deadline, DateTime(2027, 4, 15));
    expect(readEnergyCheque('${vBase}Valable jusqu\'au 12 foo 2027')?.deadline, isNull);
    expect(readEnergyCheque(vBase)?.deadline, isNull);
  });
}
