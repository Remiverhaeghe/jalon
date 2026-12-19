import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement_pdf.dart';

void main() {
  test('les soldes avec un signe « + » ou « - » et des étoiles autour se lisent', () {
    expect(statementBalanceOf('*** NOUVEAU SOLDE AU 31/12/2026 + 1 382,01 ***'), 138201);
    expect(statementBalanceOf('SOLDE PRECEDENT AU 30/11/2026 - 100,00'), -10000);
    expect(statementBalanceOf('SOLDE PRECEDENT AU 30/11/2026 + 100,00'), 10000);
    expect(statementBalanceOf('NOUVEAU SOLDE 62,50 D'), -6250);
    expect(statementBalanceOf('Libellé sans solde 12,00'), isNull);
  });
}
