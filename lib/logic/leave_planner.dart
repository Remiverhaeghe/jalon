/// Aide à poser ses congés : jours fériés de France, fin de la période de congés, jours de
/// fractionnement et meilleures périodes à poser (le plus de repos pour le moins de jours posés), en
/// tenant compte d'un jour non travaillé par semaine (temps partiel).
library;

DateTime _day(int pYear, int pMonth, int pDay) => DateTime(pYear, pMonth, pDay);

/// Dimanche de Pâques de [pYear] (calendrier grégorien, méthode de Meeus).
DateTime easterSunday(int pYear) {
  final vA = pYear % 19;
  final vB = pYear ~/ 100;
  final vC = pYear % 100;
  final vD = vB ~/ 4;
  final vE = vB % 4;
  final vF = (vB + 8) ~/ 25;
  final vG = (vB - vF + 1) ~/ 3;
  final vH = (19 * vA + vB - vD - vG + 15) % 30;
  final vI = vC ~/ 4;
  final vK = vC % 4;
  final vL = (32 + 2 * vE + 2 * vI - vH - vK) % 7;
  final vM = (vA + 11 * vH + 22 * vL) ~/ 451;
  final vMonth = (vH + vL - 7 * vM + 114) ~/ 31;
  final vDay = (vH + vL - 7 * vM + 114) % 31 + 1;

  return _day(pYear, vMonth, vDay);
}

/// Les onze jours fériés de [pYear] en France métropolitaine.
Set<DateTime> frenchHolidays(int pYear) {
  final vEaster = easterSunday(pYear);

  return {
    _day(pYear, 1, 1),
    vEaster.add(const Duration(days: 1)),
    _day(pYear, 5, 1),
    _day(pYear, 5, 8),
    vEaster.add(const Duration(days: 39)),
    vEaster.add(const Duration(days: 50)),
    _day(pYear, 7, 14),
    _day(pYear, 8, 15),
    _day(pYear, 11, 1),
    _day(pYear, 11, 11),
    _day(pYear, 12, 25),
  };
}

/// Fin (31 mai) de la période de congés qui contient [pDate] : les congés de la période qui
/// s'achève se prennent jusque-là.
DateTime leavePeriodEnd(DateTime pDate) =>
    _day(pDate.month >= 6 ? pDate.year + 1 : pDate.year, 5, 31);

/// Jours supplémentaires de fractionnement pour [pDaysOutside] jours de congé principal pris entre
/// le 1er novembre et le 30 avril : 1 jour de 3 à 5, 2 jours à partir de 6, sinon rien. La loi les
/// compte en jours ouvrables ; un accord d'entreprise ou de branche peut en décider autrement.
int fractionBonus(int pDaysOutside) => pDaysOutside >= 6
    ? 2
    : pDaysOutside >= 3
    ? 1
    : 0;

/// Vrai quand [pDate] est hors de la période du 1er mai au 31 octobre.
bool outsideMainLeavePeriod(DateTime pDate) => pDate.month >= 11 || pDate.month <= 4;

/// Une période à poser : les jours de congé à prendre, et le repos d'affilée qu'ils donnent avec les
/// week-ends, jours fériés et jours non travaillés autour.
class LeaveWindow {
  const LeaveWindow({
    required this.start,
    required this.end,
    required this.leaveDays,
    required this.chargedDays,
    required this.restStart,
    required this.restEnd,
    required this.outsideDays,
  });

  /// Premier et dernier jour de congé.
  final DateTime start;
  final DateTime end;

  /// Jours à poser (hors week-ends, fériés et jour non travaillé).
  final int leaveDays;

  /// Jours réellement décomptés du solde : les jours à poser, plus le jour non travaillé de la
  /// semaine quand il tombe dans le repos d'affilée (en jours ouvrés, week-ends et fériés exclus).
  final int chargedDays;

  /// Premier et dernier jour du repos d'affilée.
  final DateTime restStart;
  final DateTime restEnd;

  /// Jours posés entre le 1er novembre et le 30 avril, qui comptent pour le fractionnement.
  final int outsideDays;

  int get restDays => restEnd.difference(restStart).inDays + 1;

  /// Jours de repos obtenus pour un jour décompté.
  double get ratio => restDays / chargedDays;
}

/// Les meilleures périodes à poser entre [pFrom] et [pTo] : au plus [pMaxLeaveDays] jours posés par
/// période, [pCount] périodes qui ne se chevauchent pas, les plus rentables d'abord.
/// [pOffWeekdays] sont les jours de semaine non travaillés (1 lundi … 5 vendredi).
List<LeaveWindow> bestLeaveWindows({
  required DateTime pFrom,
  required DateTime pTo,
  required int pMaxLeaveDays,
  Set<int> pOffWeekdays = const {},
  int pCount = 6,
}) {
  final vHolidays = <DateTime>{
    for (var vYear = pFrom.year - 1; vYear <= pTo.year + 1; vYear++) ...frenchHolidays(vYear),
  };
  bool off(DateTime pDate) =>
      pDate.weekday >= 6 || pOffWeekdays.contains(pDate.weekday) || vHolidays.contains(pDate);
  DateTime next(DateTime pDate, int pStep) => _day(pDate.year, pDate.month, pDate.day + pStep);
  final vFrom = _day(pFrom.year, pFrom.month, pFrom.day);
  final vTo = _day(pTo.year, pTo.month, pTo.day);
  final vFound = <LeaveWindow>[];
  for (var vStart = vFrom; !vStart.isAfter(vTo); vStart = next(vStart, 1)) {
    if (off(vStart) || !off(next(vStart, -1))) {
      continue;
    }
    var vLeave = 0;
    var vOutside = 0;
    for (var vEnd = vStart; !vEnd.isAfter(vTo); vEnd = next(vEnd, 1)) {
      if (!off(vEnd)) {
        vLeave++;
        if (outsideMainLeavePeriod(vEnd)) {
          vOutside++;
        }
      }
      if (vLeave > pMaxLeaveDays) {
        break;
      }
      if (off(vEnd) || !off(next(vEnd, 1))) {
        continue;
      }
      var vRestStart = vStart;
      while (off(next(vRestStart, -1))) {
        vRestStart = next(vRestStart, -1);
      }
      var vRestEnd = vEnd;
      while (off(next(vRestEnd, 1))) {
        vRestEnd = next(vRestEnd, 1);
      }
      // Le jour non travaillé pris dans le repos d'affilée est décompté avec les jours posés
      var vOffInside = 0;
      for (var vDay = vRestStart; !vDay.isAfter(vRestEnd); vDay = next(vDay, 1)) {
        if (pOffWeekdays.contains(vDay.weekday) && !vHolidays.contains(vDay)) {
          vOffInside++;
        }
      }
      if (vLeave + vOffInside > pMaxLeaveDays) {
        continue;
      }
      vFound.add(
        LeaveWindow(
          start: vStart,
          end: vEnd,
          leaveDays: vLeave,
          chargedDays: vLeave + vOffInside,
          restStart: vRestStart,
          restEnd: vRestEnd,
          outsideDays: vOutside,
        ),
      );
    }
  }
  vFound.sort((pA, pB) {
    final vByRatio = pB.ratio.compareTo(pA.ratio);

    return vByRatio != 0 ? vByRatio : pB.restDays.compareTo(pA.restDays);
  });
  final rPicked = <LeaveWindow>[];
  for (final vWindow in vFound) {
    if (rPicked.length >= pCount) {
      break;
    }
    final vOverlaps = rPicked.any(
      (pOne) =>
          !vWindow.restStart.isAfter(pOne.restEnd) && !pOne.restStart.isAfter(vWindow.restEnd),
    );
    if (!vOverlaps && vWindow.restDays >= 4 && vWindow.ratio >= 1.8) {
      rPicked.add(vWindow);
    }
  }
  rPicked.sort((pA, pB) => pA.start.compareTo(pB.start));

  return rPicked;
}
