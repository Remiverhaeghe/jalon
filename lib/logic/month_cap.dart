/// Cap du mois : ce qu'on peut encore dépenser par jour jusqu'à la fin du mois, calculé à
/// l'ouverture d'après les relevés rangés et gardé dans les réglages pour l'accueil.
library;

import 'savings.dart';
import 'statement.dart';
import 'statement_accounts.dart';
import 'statement_categories.dart';

/// Clé du réglage où le cap est gardé.
const monthCapKey = 'monthCap';

enum CapLight { good, watch, bad }

/// Le cap d'un mois : [perDayCents] par jour sur [daysLeft] jours, pour le mois [month].
class MonthCap {
  const MonthCap({required this.month, required this.perDayCents, required this.daysLeft});

  final DateTime month;
  final int perDayCents;
  final int daysLeft;

  /// Rouge sous zéro, orange sous 10 € par jour, vert au-dessus.
  CapLight get light => perDayCents < 0
      ? CapLight.bad
      : perDayCents < capWatchCents
      ? CapLight.watch
      : CapLight.good;

  Map<String, Object?> toJson() => {
    'm': '${month.year}-${month.month}',
    'p': perDayCents,
    'd': daysLeft,
  };

  static MonthCap? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vMonth = pJson['m'];
    final vPer = pJson['p'];
    final vDays = pJson['d'];
    if (vMonth is! String || vPer is! int || vDays is! int) {
      return null;
    }
    final vParts = vMonth.split('-');
    final vYear = vParts.length == 2 ? int.tryParse(vParts[0]) : null;
    final vMon = vParts.length == 2 ? int.tryParse(vParts[1]) : null;
    if (vYear == null || vMon == null || vMon < 1 || vMon > 12) {
      return null;
    }

    return MonthCap(month: DateTime(vYear, vMon), perDayCents: vPer, daysLeft: vDays);
  }
}

/// Sous ce montant par jour, le feu passe à l'orange : 10 €.
const capWatchCents = 1000;

/// Le cap du mois de [pNow] d'après [pLines] ; null sans prévision (aucune opération du mois, ou
/// dernier jour du mois).
MonthCap? monthCapOf(
  List<StatementLine> pLines,
  DateTime pNow, {
  Map<String, StatementCategory> pOverrides = const {},
  int pReserveCents = 0,
}) {
  final vForecast = monthForecast(pLines, pNow, pOverrides: pOverrides);
  if (vForecast == null) {
    return null;
  }

  final vLeft = vForecast.projectedLeftCents - pReserveCents;

  return MonthCap(
    month: DateTime(pNow.year, pNow.month),
    perDayCents: vForecast.daysLeft <= 0 ? vLeft : (vLeft / vForecast.daysLeft).round(),
    daysLeft: vForecast.daysLeft,
  );
}

/// Ce qu'il reste à mettre de côté ce mois-ci pour tenir le rythme des objectifs : la somme de
/// leurs mises mensuelles, moins l'épargne déjà partie dans les relevés du mois de [pNow] ; jamais
/// négatif. Les objectifs atteints ne comptent pas.
int capReserveCents(
  Iterable<SavingsGoal> pGoals,
  List<StatementLine> pLines,
  DateTime pNow, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vPlanned = pGoals
      .where((pGoal) => !pGoal.reached)
      .fold(0, (pSum, pGoal) => pSum + pGoal.monthlyCents);
  var vSaved = 0;
  for (final vLine in pLines) {
    if (vLine.date.year == pNow.year &&
        vLine.date.month == pNow.month &&
        vLine.cents < 0 &&
        categorize(vLine.label, vLine.cents, pOverrides: pOverrides) ==
            StatementCategory.savings) {
      vSaved -= vLine.cents;
    }
  }

  return vPlanned > vSaved ? vPlanned - vSaved : 0;
}

/// Le cap gardé [pSaved] s'il date du mois de [pNow], sinon null (un cap ancien ne s'affiche pas).
MonthCap? currentCap(MonthCap? pSaved, DateTime pNow) {
  if (pSaved == null || pSaved.month.year != pNow.year || pSaved.month.month != pNow.month) {
    return null;
  }

  return pSaved;
}
