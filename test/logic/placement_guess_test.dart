import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/placement_guess.dart';
import 'package:jalon/logic/statement_money.dart';

MonthRow _row(int pMonth, int pIncome, int pSpent) =>
    MonthRow(month: DateTime(2026, pMonth), incomeCents: pIncome, spentCents: pSpent);

void main() {
  test('rien à lire : tout reste vide', () {
    final vGuess = guessPlacement(pAvailableCents: null, pHeldCents: 0, pMonths: const []);
    expect(vGuess.isEmpty, isTrue);
  });

  test('le solde est le disponible moins ce qui est déjà placé', () {
    final vGuess = guessPlacement(pAvailableCents: 500000, pHeldCents: 350000, pMonths: const []);
    expect(vGuess.balanceCents, 150000);
    expect(vGuess.spentCents, isNull);
  });

  test('un solde nul ou négatif n\'est pas proposé', () {
    final vGuess = guessPlacement(pAvailableCents: 100000, pHeldCents: 100000, pMonths: const []);
    expect(vGuess.balanceCents, isNull);
  });

  test('dépenses : moyenne des trois derniers mois ; versement : moitié du reste, par 10 €', () {
    final vGuess = guessPlacement(
      pAvailableCents: null,
      pHeldCents: 0,
      pMonths: [
        _row(1, 300000, 290000),
        _row(2, 300000, 200000),
        _row(3, 300000, 210000),
        _row(4, 300000, 220000),
      ],
    );
    expect(vGuess.spentCents, 210000);
    expect(vGuess.monthlyCents, 45000);
  });

  test('mois déficitaires : pas de versement proposé', () {
    final vGuess = guessPlacement(
      pAvailableCents: null,
      pHeldCents: 0,
      pMonths: [_row(1, 100000, 150000)],
    );
    expect(vGuess.spentCents, 150000);
    expect(vGuess.monthlyCents, isNull);
  });

  test('un mois sans dépense est ignoré', () {
    final vGuess = guessPlacement(
      pAvailableCents: null,
      pHeldCents: 0,
      pMonths: [_row(1, 100000, 0), _row(2, 200000, 100000)],
    );
    expect(vGuess.spentCents, 100000);
    expect(vGuess.monthlyCents, 50000);
  });
}
