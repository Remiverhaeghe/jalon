import 'statement.dart';
import 'statement_categories.dart';
import 'statement_recurring.dart';
import 'statement_review.dart';

/// Pistes tirées d'un relevé : ce qui mérite un coup d'œil, sans jamais dire quoi décider.
enum AdviceKind {
  overspend,
  decliningMonths,
  thinMargin,
  fees,
  manyRecurring,
  cashHigh,
  topCategory,
}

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
  final vIncome = incomeCents(pLines, pOverrides: pOverrides);
  final vMonthlySpent = (vTotalSpent / vMonths).round();
  final vMonthlyIncome = (vIncome / vMonths).round();
  final rAdvice = <Advice>[];

  if (vMonthlyIncome > 0 && vMonthlySpent > vMonthlyIncome) {
    rAdvice.add(
      Advice(AdviceKind.overspend, first: vMonthlySpent - vMonthlyIncome, second: vMonthlyIncome),
    );
  } else if (vMonthlyIncome > 0) {
    final vDeficit = lastDeficitStreak(pLines);
    if (vDeficit != null) {
      rAdvice.add(Advice(AdviceKind.decliningMonths, first: vDeficit));
    }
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

/// Nombre de mois d'affilée, à la fin des lignes, où les sorties dépassent les entrées pour
/// déclencher la piste « le solde baisse ».
const decliningStreakMonths = 3;

/// Total des déficits des [decliningStreakMonths] derniers mois quand chacun de ces mois se suit et
/// finit en négatif ; nul sinon (moins de trois mois, un mois positif, un mois manquant).
int? lastDeficitStreak(List<StatementLine> pLines) {
  final vNet = <int, int>{};
  for (final vLine in pLines) {
    final vKey = vLine.date.year * 12 + vLine.date.month;
    vNet[vKey] = (vNet[vKey] ?? 0) + vLine.cents;
  }
  final vKeys = vNet.keys.toList()..sort();
  if (vKeys.length < decliningStreakMonths) {
    return null;
  }
  final vLast = vKeys.sublist(vKeys.length - decliningStreakMonths);
  for (var vIndex = 0; vIndex < vLast.length; vIndex++) {
    if (vLast[vIndex] != vLast.first + vIndex || vNet[vLast[vIndex]]! >= 0) {
      return null;
    }
  }

  return -vLast.fold(0, (pSum, pKey) => pSum + vNet[pKey]!);
}
