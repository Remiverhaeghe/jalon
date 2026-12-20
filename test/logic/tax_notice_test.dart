import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/tax_notice.dart';

void main() {
  test('le taux est lu après « taux de prélèvement »', () {
    expect(readTaxRate('Avis\nVotre taux de prélèvement à la source : 12,5 %'), 12.5);
    expect(readTaxRate('TAUX PERSONNALISÉ 7 %'), 7);
    expect(readTaxRate('Taux du foyer\u00a0: 0,0\u00a0%'), 0);
  });

  test('un texte sans taux, ou un taux absurde, ne donne rien', () {
    expect(readTaxRate('Montant à payer 1 200 %'), isNull);
    expect(readTaxRate('taux de prélèvement : 80 %'), isNull);
    expect(readTaxRate(''), isNull);
  });
}
