import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_categories.dart';
import 'package:jalon/logic/statement_item.dart';
import 'package:jalon/logic/statement_recurring.dart';
import 'package:jalon/logic/statement_review.dart';

StatementLine _line(DateTime pDate, String pLabel, int pCents) =>
    StatementLine(date: pDate, label: pLabel, cents: pCents);

List<StatementLine> _monthly(String pLabel, int pCents, {int pCount = 4}) => [
  for (var vIndex = 0; vIndex < pCount; vIndex++)
    _line(DateTime(2026, 8 + vIndex, 5), '$pLabel ${vIndex}9', pCents),
];

JalonItem _sub(String pName, int pCents, {bool pStopped = false}) => JalonItem(
  id: pName,
  family: DueFamily.subscription,
  name: pName,
  amountCents: pCents,
  period: BillingPeriod.monthly,
  stopped: pStopped,
);

void main() {
  group('abonnements saisis mais plus prélevés', () {
    final vLines = [..._monthly('Fibre Test', -2999), ..._monthly('Autre Test', -500)];

    test('un abonnement absent du relevé est signalé', () {
      final vUnseen = unseenSubscriptions([_sub('Streaming', 1349), _sub('Fibre', 2999)], vLines);

      expect(vUnseen.map((pItem) => pItem.name), ['Streaming']);
    });

    test('un abonnement résilié ou un relevé trop court ne disent rien', () {
      expect(unseenSubscriptions([_sub('Streaming', 1349, pStopped: true)], vLines), isEmpty);
      expect(
        unseenSubscriptions([_sub('Streaming', 1349)], [_line(DateTime(2026, 8, 5), 'X', -1)]),
        isEmpty,
      );
      expect(unseenSubscriptions([_sub('Streaming', 1349)], const []), isEmpty);
    });
  });

  group('doublons', () {
    test('même commerçant, même montant, à deux jours', () {
      final vLines = [
        _line(DateTime(2026, 11, 3), 'Assurance Test', -3200),
        _line(DateTime(2026, 11, 5), 'Assurance Test', -3200),
        _line(DateTime(2026, 11, 20), 'Assurance Test', -3200),
      ];
      final vFound = duplicateCharges(vLines);

      expect(vFound.length, 1);
      expect(vFound.single.second.date, DateTime(2026, 11, 5));
    });

    test('petits montants, courses et espèces sont écartés', () {
      final vLines = [
        _line(DateTime(2026, 11, 3), 'Boulangerie Test', -300),
        _line(DateTime(2026, 11, 4), 'Boulangerie Test', -300),
        _line(DateTime(2026, 11, 3), 'Carrefour Test', -3000),
        _line(DateTime(2026, 11, 4), 'Carrefour Test', -3000),
        _line(DateTime(2026, 11, 3), 'Retrait DAB', -5000),
        _line(DateTime(2026, 11, 4), 'Retrait DAB', -5000),
      ];

      expect(duplicateCharges(vLines), isEmpty);
    });
  });

  group('mois par mois', () {
    final vLines = [
      _line(DateTime(2026, 9, 10), 'Carrefour Test', -20000),
      _line(DateTime(2026, 10, 10), 'Carrefour Test', -22000),
      _line(DateTime(2026, 11, 10), 'Carrefour Test', -40000),
      _line(DateTime(2026, 11, 12), 'Netflix', -1349),
    ];

    test('dépenses regroupées par mois, dans l\'ordre', () {
      final vMonths = spendingByMonth(vLines);

      expect(vMonths.keys.toList(), [DateTime(2026, 9), DateTime(2026, 10), DateTime(2026, 11)]);
      expect(vMonths[DateTime(2026, 11)]![StatementCategory.groceries], 40000);
    });

    test('la famille qui monte est repérée, pas celle qui est stable', () {
      final vTrends = risingCategories(spendingByMonth(vLines));

      expect(vTrends.length, 1);
      expect(vTrends.single.category, StatementCategory.groceries);
      expect(vTrends.single.averageCents, 21000);
      expect(vTrends.single.gapCents, 19000);
    });

    test('un seul mois : rien à comparer', () {
      expect(risingCategories(spendingByMonth([vLines.first])), isEmpty);
    });
  });

  group('reste à vivre, prêts, budgets', () {
    final vLines = [
      _line(DateTime(2026, 11, 1), 'VIR Salaire Test', 210000),
      ..._monthly('ECH PRET Test', -60000),
      ..._monthly('Streaming Test', -1200),
    ];
    final vFound = detectSubscriptions(vLines);

    test('reste à vivre', () {
      final vLeft = leftToLive(vLines, vFound, DateTime(2026, 11, 20));

      expect(vLeft.incomeCents, 210000);
      expect(vLeft.fixedCents, 61200);
      expect(vLeft.leftCents, 148800);
    });

    test('les échéances de prêt', () {
      final vLoans = detectedLoans(vFound);

      expect(vLoans.length, 1);
      expect(vLoans.single.cents, 60000);
    });

    test('budget : atteint, proche, dépassé', () {
      final vBudget = [
        _line(DateTime(2026, 11, 3), 'Netflix', -1400),
        _line(DateTime(2026, 11, 4), 'Carrefour Test', -9000),
        _line(DateTime(2026, 10, 4), 'Carrefour Test', -99000),
      ];
      final vStatuses = budgetStatuses(vBudget, {
        StatementCategory.leisure: 1500,
        StatementCategory.groceries: 8000,
        StatementCategory.health: 5000,
      }, DateTime(2026, 11, 15));

      expect(vStatuses[0].warning, isTrue);
      expect(vStatuses[1].over, isTrue);
      expect(vStatuses[2].spentCents, 0);
      expect(vStatuses[2].ratio, 0);
    });

    test('plafond nul : pas de division par zéro', () {
      const vStatus = BudgetStatus(category: StatementCategory.cash, spentCents: 5, limitCents: 0);

      expect(vStatus.ratio, 0);
      expect(vStatus.over, isFalse);
    });
  });

  group('plusieurs relevés', () {
    test('les doublons entre fichiers disparaissent, pas les achats identiques d\'un jour', () {
      final vA = [
        _line(DateTime(2026, 11, 1), 'Cafe Test', -250),
        _line(DateTime(2026, 11, 1), 'Cafe Test', -250),
      ];
      final vB = [
        _line(DateTime(2026, 11, 1), 'Cafe Test', -250),
        _line(DateTime(2026, 11, 2), 'Autre Test', -100),
      ];
      final vMerged = mergeStatements([vA, vB]);

      expect(vMerged.length, 3);
      expect(vMerged.where((pLine) => pLine.label == 'Cafe Test').length, 2);
    });
  });

  group('prix qui change', () {
    test('un prélèvement plus cher que la fiche', () {
      final vFound = detectSubscriptions(_monthly('Streaming Test', -1499));
      final vDrifts = priceDrifts(vFound, [_sub('Streaming', 1349)]);

      expect(vDrifts.length, 1);
      expect(vDrifts.single.gapCents, 150);
      expect(priceDrifts(vFound, [_sub('Streaming', 1499)]), isEmpty);
      expect(priceDrifts(vFound, [_sub('Fibre', 1349)]), isEmpty);
    });
  });

  group('JSON des choix', () {
    test('familles choisies : aller-retour, familles inconnues ignorées', () {
      final vJson = rulesToJson({'streaming': StatementCategory.leisure});

      expect(rulesFromJson(vJson), {'streaming': StatementCategory.leisure});
      expect(rulesFromJson({'x': 'inconnue'}), isEmpty);
      expect(rulesFromJson(3), isEmpty);
    });

    test('budgets : aller-retour, plafonds invalides ignorés', () {
      final vJson = budgetsToJson({StatementCategory.groceries: 30000});

      expect(budgetsFromJson(vJson), {StatementCategory.groceries: 30000});
      expect(budgetsFromJson({'cash': 0, 'fees': -5, 'other': 'x'}), isEmpty);
      expect(budgetsFromJson(null), isEmpty);
    });
  });
}
