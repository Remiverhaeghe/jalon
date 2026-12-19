/// Grosses dépenses d'une année et somme à mettre de côté chaque mois pour les couvrir : les
/// abonnements payés tous les trimestres ou chaque année (assurances, contrats) et les entretiens
/// dont le coût moyen est connu. Un abonnement mensuel n'est pas une « grosse » dépense : il est
/// déjà lissé. Les montants viennent de ce qui est noté, sans hausse de prix.
library;

import 'agenda.dart';
import 'due.dart';
import 'item.dart';
import 'money.dart';
import 'rental.dart';

/// Montant minimal pour compter comme une grosse dépense, en centimes.
const bigExpenseMinCents = 5000;

/// Jour prévu de la taxe foncière quand elle n'est pas encore payée : le 15 octobre.
const propertyTaxMonth = 10;
const propertyTaxDay = 15;

/// Une dépense de l'année : l'élément (ou le logement loué pour sa taxe foncière), le jour prévu et
/// le montant.
class BigExpense {
  const BigExpense({
    this.item,
    this.propertyTaxUnit,
    this.installment = false,
    required this.date,
    required this.cents,
  });

  final JalonItem? item;

  /// Nom du logement loué quand la dépense est sa taxe foncière.
  final String? propertyTaxUnit;

  /// Acompte mensuel du prélèvement à la source.
  final bool installment;
  final DateTime date;
  final int cents;

  String get name => item?.name ?? propertyTaxUnit ?? '';
}

/// Le jour du mois où l'acompte du prélèvement à la source est prélevé.
const installmentDay = 15;

/// Les douze acomptes mensuels de [pYear] ; aucun sans montant.
List<BigExpense> installmentExpenses(int pCents, int pYear) => [
  if (pCents > 0)
    for (var vMonth = 1; vMonth <= 12; vMonth++)
      BigExpense(installment: true, date: DateTime(pYear, vMonth, installmentDay), cents: pCents),
];

/// Taxe foncière de chaque logement loué pour [pYear] : celle déjà payée, avec son jour, ou, à
/// défaut, celle de l'année d'avant prévue le 15 octobre.
List<BigExpense> propertyTaxExpenses(RentalData pRental, int pYear) {
  final rList = <BigExpense>[];
  for (final vUnit in pRental.units) {
    final vPaid = pRental
        .expensesOf(vUnit.id, pYear)
        .where((pExpense) => pExpense.kind == RentalExpenseKind.propertyTax)
        .toList();
    if (vPaid.isNotEmpty) {
      for (final vExpense in vPaid) {
        rList.add(
          BigExpense(
            propertyTaxUnit: vUnit.name,
            date: vExpense.paidOn,
            cents: vExpense.amountCents,
          ),
        );
      }
      continue;
    }
    final vLast = pRental
        .expensesOf(vUnit.id, pYear - 1)
        .where((pExpense) => pExpense.kind == RentalExpenseKind.propertyTax)
        .fold<int>(0, (pSum, pExpense) => pSum + pExpense.amountCents);
    if (vLast > 0) {
      rList.add(
        BigExpense(
          propertyTaxUnit: vUnit.name,
          date: DateTime(pYear, propertyTaxMonth, propertyTaxDay),
          cents: vLast,
        ),
      );
    }
  }

  return rList;
}

int _floorDiv(int pA, int pB) => (pA / pB).floor();

/// Jours d'une série qui part de [pAnchor] et avance de [pEvery] mois, restreinte à l'année [pYear].
Iterable<DateTime> _seriesInYear(DateTime pAnchor, int pEvery, int pYear) sync* {
  final vMonths = pYear * 12 - (pAnchor.year * 12 + pAnchor.month - 1);
  final vFirst = _floorDiv(vMonths, pEvery) - 1;
  for (var vStep = vFirst; vStep <= vFirst + 12 ~/ pEvery + 3; vStep++) {
    final vDate = addMonths(pAnchor, vStep * pEvery);
    if (vDate.year == pYear) {
      yield vDate;
    }
  }
}

/// Coût moyen d'un passage d'après l'historique ; null sans coût noté.
int? _averageCost(JalonItem pItem) {
  final vCosts = [
    for (final vEntry in pItem.history)
      if (vEntry.costCents != null) vEntry.costCents!,
  ];
  if (vCosts.isEmpty) {
    return null;
  }

  return (vCosts.reduce((pA, pB) => pA + pB) / vCosts.length).round();
}

/// Grosses dépenses de [pYear], dans l'ordre des dates. Une dépense en dessous de [pMinCents] n'est
/// pas comptée.
List<BigExpense> bigExpensesOfYear(
  Iterable<JalonItem> pItems,
  int pYear, {
  int pMinCents = bigExpenseMinCents,
  RentalData? pRental,
  int pInstallmentCents = 0,
}) {
  final rList = <BigExpense>[
    if (pRental != null) ...propertyTaxExpenses(pRental, pYear),
    ...installmentExpenses(pInstallmentCents, pYear),
  ];
  for (final vItem in pItems) {
    if (vItem.stopped) {
      continue;
    }
    switch (vItem.family) {
      case DueFamily.subscription:
        final vAmount = vItem.amountCents;
        final vAnchor = vItem.renewal;
        final vPeriod = vItem.period;
        if (vAmount == null ||
            vAnchor == null ||
            vPeriod == null ||
            vPeriod == BillingPeriod.monthly ||
            vAmount < pMinCents) {
          continue;
        }
        for (final vDate in _seriesInYear(vAnchor, vPeriod.months, pYear)) {
          rList.add(BigExpense(item: vItem, date: vDate, cents: vAmount));
        }
      case DueFamily.upkeep:
        final vCost = _averageCost(vItem);
        final vEvery = vItem.everyMonths;
        final vFirst = nextMaintenance(vItem);
        if (vCost == null || vCost < pMinCents || vEvery == null || vEvery <= 0 || vFirst == null) {
          continue;
        }
        for (final vDate in _seriesInYear(vFirst, vEvery, pYear)) {
          rList.add(BigExpense(item: vItem, date: vDate, cents: vCost));
        }
      case DueFamily.warranty:
        continue;
    }
  }
  rList.sort((pA, pB) => pA.date.compareTo(pB.date));

  return rList;
}

/// Ce qu'il faut mettre de côté pour couvrir les grosses dépenses d'une année.
class Provision {
  const Provision({
    required this.totalCents,
    required this.monthlyCents,
    required this.remainingCents,
    required this.monthsLeft,
    required this.remainingMonthlyCents,
  });

  /// Total des grosses dépenses de l'année.
  final int totalCents;

  /// Un douzième du total : la mise de côté d'un mois sur une année entière.
  final int monthlyCents;

  /// Ce qui reste à payer à partir d'aujourd'hui.
  final int remainingCents;

  /// Mois qui restent, celui d'aujourd'hui compris ; 0 pour une autre année que la courante.
  final int monthsLeft;

  /// Ce qui reste à payer divisé par les mois qui restent.
  final int remainingMonthlyCents;
}

/// Provision de l'année [pYear] d'après [pExpenses] à la date [pNow].
Provision provisionFor(List<BigExpense> pExpenses, int pYear, DateTime pNow) {
  final vTotal = pExpenses.fold<int>(0, (pSum, v) => pSum + v.cents);
  final vToday = DateTime(pNow.year, pNow.month, pNow.day);
  final vRemaining = pYear == pNow.year
      ? pExpenses.where((v) => !v.date.isBefore(vToday)).fold<int>(0, (pSum, v) => pSum + v.cents)
      : (pYear > pNow.year ? vTotal : 0);
  final vMonthsLeft = pYear == pNow.year ? 13 - pNow.month : (pYear > pNow.year ? 12 : 0);

  return Provision(
    totalCents: vTotal,
    monthlyCents: perMonthCents(vTotal),
    remainingCents: vRemaining,
    monthsLeft: vMonthsLeft,
    remainingMonthlyCents: vMonthsLeft == 0 ? 0 : (vRemaining / vMonthsLeft).round(),
  );
}

/// Total des grosses dépenses de chaque mois de l'année : douze valeurs, janvier en premier.
List<int> monthTotals(List<BigExpense> pExpenses) {
  final rTotals = List<int>.filled(12, 0);
  for (final vExpense in pExpenses) {
    rTotals[vExpense.date.month - 1] += vExpense.cents;
  }

  return rTotals;
}
