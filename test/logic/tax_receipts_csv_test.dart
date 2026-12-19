import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/tax_receipts.dart';

void main() {
  test('le CSV garde l\'année demandée, trie par date et neutralise les formules', () {
    final vCsv = exportReceiptsCsv([
      TaxReceipt(
        id: 'b',
        kind: ReceiptKind.childcare,
        date: DateTime(2026, 9, 1),
        cents: 12005,
        label: '=Crèche; "A"',
      ),
      TaxReceipt(id: 'a', kind: ReceiptKind.donation, date: DateTime(2026, 1, 5), cents: 700),
      TaxReceipt(id: 'c', kind: ReceiptKind.donation, date: DateTime(2025, 1, 5), cents: 900),
    ], 2026);

    expect(
      vCsv,
      'date;famille;case;organisme;montant\n'
      '2026-01-05;donation;7UF;;7,00\n'
      '2026-09-01;childcare;7GA;"\'=Crèche; ""A""";120,05\n'
      '\n'
      'famille;case;depense;retenu;avantage\n'
      'donation;7UF;7,00;7,00;4,62\n'
      'childcare;7GA;120,05;120,05;60,02\n',
    );
  });

  test('sans reçu, seul l\'en-tête reste', () {
    expect(exportReceiptsCsv(const [], 2026), 'date;famille;case;organisme;montant\n');
  });
}
