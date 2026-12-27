import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/month_insights.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_categories.dart';

StatementLine _line(int pYear, int pMonth, int pDay, String pLabel, int pCents) =>
    StatementLine(date: DateTime(pYear, pMonth, pDay), label: pLabel, cents: pCents);

/// 14 mois d'octobre 2025 à novembre 2026 : loyer fixe, courses, et du chauffage plus lourd l'hiver.
List<StatementLine> _lines({int pLastExtra = 0}) {
  final rLines = <StatementLine>[];
  for (var vIndex = 0; vIndex < 14; vIndex++) {
    final vYear = 2025 + (9 + vIndex) ~/ 12;
    final vMonth = (9 + vIndex) % 12 + 1;
    rLines
      ..add(_line(vYear, vMonth, 3, 'PRLV Loyer Test', -60000))
      ..add(_line(vYear, vMonth, 12, 'CARTE Carrefour Test', -30000))
      ..add(
        _line(vYear, vMonth, 20, 'PRLV Edf Test', vMonth == 12 || vMonth == 1 ? -30000 : -4000),
      );
  }
  if (pLastExtra > 0) {
    rLines.add(_line(2026, 11, 25, 'CARTE Garage Test', -pLastExtra));
  }

  return rLines;
}

void main() {
  group('typicalMonth', () {
    test('la médiane des mois d\'avant, et le dernier mois', () {
      final vTypical = typicalMonth(_lines())!;

      expect(vTypical.months, 12);
      expect(vTypical.typicalCents, 94000);
      expect(vTypical.lastCents, 94000);
      expect(vTypical.percent, 0);
      expect(vTypical.unusual, isFalse);
    });

    test('un mois bien plus lourd sort de l\'ordinaire', () {
      final vTypical = typicalMonth(_lines(pLastExtra: 50000))!;

      expect(vTypical.gapCents, 50000);
      expect(vTypical.percent, 53);
      expect(vTypical.unusual, isTrue);
    });

    test('null sans assez de mois', () {
      expect(typicalMonth(const []), isNull);
      expect(typicalMonth(_lines().take(9)), isNull);
    });

    test('pas de pourcentage quand le mois type est nul', () {
      const vTypical = TypicalMonth(typicalCents: 0, lastCents: 100, months: 3);

      expect(vTypical.percent, isNull);
      expect(vTypical.unusual, isFalse);
    });
  });

  group('monthTippers', () {
    test('donne ce qui fait monter le mois, sans les paiements réguliers', () {
      final vTippers = monthTippers(_lines(pLastExtra: 50000));

      expect(vTippers, hasLength(1));
      expect(vTippers.single.label, 'CARTE Garage Test');
    });

    test('rien quand le mois reste dans l\'ordinaire', () {
      expect(monthTippers(_lines()), isEmpty);
    });
  });

  group('yearAgoComparison', () {
    test('compare novembre 2026 à novembre 2025 par famille', () {
      final vFound = yearAgoComparison(_lines(pLastExtra: 20000));
      final vGroceries = vFound.firstWhere((pOne) => pOne.category == StatementCategory.groceries);

      expect(vGroceries.nowCents, 30000);
      expect(vGroceries.beforeCents, 30000);
      expect(vGroceries.percent, 0);
      expect(vFound.first.nowCents, greaterThanOrEqualTo(vFound.last.nowCents));
    });

    test('vide sans le même mois l\'an dernier, ou sans ligne', () {
      expect(yearAgoComparison(_lines().skip(3 * 8)), isEmpty);
      expect(yearAgoComparison(const []), isEmpty);
    });

    test('une famille nouvelle n\'a pas de pourcentage', () {
      final vFound = yearAgoComparison([
        _line(2025, 11, 5, 'CARTE Carrefour Test', -3000),
        _line(2026, 11, 5, 'CARTE Carrefour Test', -3000),
        _line(2026, 11, 6, 'PRLV Edf Test', -5000),
      ]);

      expect(vFound.firstWhere((pOne) => pOne.category == StatementCategory.bills).percent, isNull);
    });
  });

  group('seasonalPeaks', () {
    test('le chauffage pèse en décembre et en janvier', () {
      final vPeaks = seasonalPeaks(_lines());

      expect(vPeaks, isNotEmpty);
      expect(vPeaks.first.category, StatementCategory.bills);
      expect([12, 1], contains(vPeaks.first.month));
      expect(vPeaks.first.timesAverage, greaterThanOrEqualTo(2));
      expect(vPeaks.map((pOne) => pOne.category).toSet(), hasLength(vPeaks.length));
    });

    test('rien sans douze mois lus', () {
      expect(seasonalPeaks(_lines().take(3 * 10)), isEmpty);
    });
  });
}
