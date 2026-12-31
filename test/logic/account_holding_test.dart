import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/account_holding.dart';
import 'package:jalon/logic/net_worth.dart';

void main() {
  test('le dernier solde du relevé donne le solde de fin et sa date', () {
    const vText =
        'SOLDE PRÉCÉDENT 1.000,00\n'
        '12/03 CARTE SUPERMARCHE 50,00\n'
        'NOUVEAU SOLDE 950,00\n';

    final vClosing = readClosingBalance(vText);

    expect(vClosing?.cents, 95000);
    expect(vClosing?.on, isNull);
    expect(readClosingBalance('rien à lire'), isNull);
  });

  test('un solde daté donne sa date et un solde débiteur est négatif', () {
    final vClosing = readClosingBalance('SOLDE DEBITEUR AU 31/03/2026 120,50\n');

    expect(vClosing?.cents, -12050);
    expect(vClosing?.on, DateTime(2026, 3, 31));
  });

  test('le compte garde les quatre derniers chiffres, le type et le solde', () {
    const vText =
        'Compte courant n° 00012345678\n'
        'NOUVEAU SOLDE 2.500,00\n';

    final vAccount = readAccount(vText);

    expect(vAccount?.reference, '5678');
    expect(vAccount?.type, 'Compte courant');
    expect(vAccount?.closingCents, 250000);
  });

  test('sans numéro de compte, rien n\'est lu', () {
    expect(readAccount('NOUVEAU SOLDE 2.500,00\n'), isNull);
  });

  test('la référence d\'un compte survit à la sauvegarde', () {
    const vHolding = Holding(
      id: 'h1',
      name: 'Livret A',
      kind: HoldingKind.available,
      cents: 100,
      reference: '5678',
    );

    expect(Holding.fromJson(vHolding.toJson())?.reference, '5678');
    expect(vHolding.stamped(DateTime(2026, 1, 2)).reference, '5678');
    expect(vHolding.withCents(5, DateTime(2026, 1, 2)).reference, '5678');
    expect(vHolding.beneficiaryChecked(DateTime(2026, 1, 2)).reference, '5678');
  });
}
