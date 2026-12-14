import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_categories.dart';

StatementLine _line(String pLabel, int pCents) =>
    StatementLine(date: DateTime(2026, 11, 3), label: pLabel, cents: pCents);

void main() {
  group('catégories', () {
    test('mots connus', () {
      expect(categorize('CARTE Carrefour Market', -4250), StatementCategory.groceries);
      expect(categorize('PRLV EDF Test', -6500), StatementCategory.bills);
      expect(categorize('SNCF Billet', -3200), StatementCategory.transport);
      expect(categorize('Pharmacie du Centre', -1290), StatementCategory.health);
      expect(categorize('Netflix', -1349), StatementCategory.leisure);
      expect(categorize('Amazon Prime', -699), StatementCategory.leisure);
      expect(categorize('Amazon Marketplace', -2500), StatementCategory.shopping);
      expect(categorize('Retrait DAB', -5000), StatementCategory.cash);
      expect(categorize('Loyer novembre', -65000), StatementCategory.housing);
      expect(categorize('Virement Livret A', -10000), StatementCategory.savings);
      expect(categorize('Frais de tenue de compte', -250), StatementCategory.fees);
    });

    test('entrée d\'argent : revenu, sauf mot de dépense connu', () {
      expect(categorize('VIR Salaire Test', 210000), StatementCategory.income);
      expect(categorize('Virement inconnu', 5000), StatementCategory.income);
      expect(categorize('CPAM remboursement', 2300), StatementCategory.health);
    });

    test('caf ne rend pas une dépense en revenu', () {
      expect(categorize('Cafe de la gare', -250), StatementCategory.leisure);
      expect(categorize('Quelque chose', -250), StatementCategory.other);
    });

    test('le choix de l\'utilisateur passe avant', () {
      final vChoice = {merchantKey('Boulangerie du Coin'): StatementCategory.leisure};

      expect(
        categorize('CARTE Boulangerie du Coin', -350, pOverrides: vChoice),
        StatementCategory.leisure,
      );
    });
  });

  group('totaux', () {
    final vLines = [
      _line('Carrefour', -4000),
      _line('Carrefour', -2000),
      _line('Netflix', -1349),
      _line('Salaire', 210000),
    ];

    test('dépenses par famille, sans les entrées', () {
      final vTotals = spendingByCategory(vLines);

      expect(vTotals[StatementCategory.groceries], 6000);
      expect(vTotals[StatementCategory.leisure], 1349);
      expect(vTotals.containsKey(StatementCategory.income), isFalse);
    });

    test('entrées d\'argent', () {
      expect(incomeCents(vLines), 210000);
    });
  });
}
