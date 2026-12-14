import 'statement.dart';
import 'statement_categories.dart';
import 'statement_recurring.dart';
import 'statement_review.dart';

/// Pistes tirées d'un relevé : ce qui mérite un coup d'œil, sans jamais dire quoi décider.
enum AdviceKind { overspend, thinMargin, fees, manyRecurring, cashHigh, topCategory }

class Advice {
  const Advice(this.kind, {this.first = 0, this.second = 0, this.category});

  final AdviceKind kind;

  /// Premier chiffre du conseil : un montant en centimes, un pourcentage ou un nombre.
  final int first;

  /// Second chiffre, quand il en faut un.
  final int second;
  final StatementCategory? category;
}

/// Part minimale d'une dépense dans le total pour être citée, en pourcentage.
const _bigShare = 30;

/// Marge mensuelle sous laquelle on signale que l'argent file, en pourcentage des entrées.
const _thinMarginPercent = 10;

/// Nombre de paiements qui reviennent à partir duquel on propose de les repasser en revue.
const manyRecurringCount = 5;

/// Pistes d'après les lignes lues, par ordre d'importance. Les chiffres sont des moyennes par mois
/// sur les mois couverts. Sans entrée d'argent, rien n'est dit sur la marge.
List<Advice> buildAdvice(
  List<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  if (pLines.isEmpty) {
    return const [];
  }
  final vMonths = {for (final vLine in pLines) monthOf(vLine.date)}.length;
  final vSpent = spendingByCategory(pLines, pOverrides: pOverrides);
  final vTotalSpent = vSpent.values.fold(0, (pSum, pValue) => pSum + pValue);
  final vIncome = incomeCents(pLines);
  final vMonthlySpent = (vTotalSpent / vMonths).round();
  final vMonthlyIncome = (vIncome / vMonths).round();
  final rAdvice = <Advice>[];

  if (vMonthlyIncome > 0 && vMonthlySpent > vMonthlyIncome) {
    rAdvice.add(
      Advice(AdviceKind.overspend, first: vMonthlySpent - vMonthlyIncome, second: vMonthlyIncome),
    );
  } else if (vMonthlyIncome > 0) {
    final vPercent = ((vMonthlyIncome - vMonthlySpent) * 100 / vMonthlyIncome).round();
    if (vPercent < _thinMarginPercent) {
      rAdvice.add(
        Advice(AdviceKind.thinMargin, first: vPercent, second: vMonthlyIncome - vMonthlySpent),
      );
    }
  }
  final vFees = vSpent[StatementCategory.fees] ?? 0;
  if (vFees > 0) {
    rAdvice.add(Advice(AdviceKind.fees, first: vFees));
  }
  final vFound = detectSubscriptions(pLines, pOverrides: pOverrides);
  final vLoans = detectedLoans(vFound);
  final vRecurring = [
    for (final vItem in vFound)
      if (!vLoans.contains(vItem)) vItem,
  ];
  if (vRecurring.length >= manyRecurringCount) {
    rAdvice.add(
      Advice(
        AdviceKind.manyRecurring,
        first: vRecurring.length,
        second: subscriptionsYearlyCents(vRecurring),
      ),
    );
  }
  if (vTotalSpent > 0) {
    final vCash = vSpent[StatementCategory.cash] ?? 0;
    if (vCash * 100 / vTotalSpent >= 15) {
      rAdvice.add(Advice(AdviceKind.cashHigh, first: (vCash * 100 / vTotalSpent).round()));
    }
    final vRows =
        vSpent.entries
            .where(
              (pEntry) =>
                  pEntry.key != StatementCategory.housing &&
                  pEntry.key != StatementCategory.savings &&
                  pEntry.key != StatementCategory.other,
            )
            .toList()
          ..sort((pA, pB) => pB.value.compareTo(pA.value));
    if (vRows.isNotEmpty && vRows.first.value * 100 / vTotalSpent >= _bigShare) {
      rAdvice.add(
        Advice(
          AdviceKind.topCategory,
          first: (vRows.first.value * 100 / vTotalSpent).round(),
          second: (vRows.first.value / vMonths).round(),
          category: vRows.first.key,
        ),
      );
    }
  }

  return rAdvice;
}
