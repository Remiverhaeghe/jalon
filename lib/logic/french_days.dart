/// Jours ouvrés français : du lundi au vendredi, hors jours fériés.
library;

/// Dimanche de Pâques de l'année [pYear] (calendrier grégorien, méthode de Meeus, Jones et
/// Butcher).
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

  return DateTime(pYear, vMonth, vDay);
}

/// Les onze jours fériés de l'année [pYear].
Set<DateTime> frenchHolidays(int pYear) {
  final vEaster = easterSunday(pYear);
  DateTime after(int pDays) => DateTime(vEaster.year, vEaster.month, vEaster.day + pDays);

  return {
    DateTime(pYear),
    after(1),
    DateTime(pYear, 5),
    DateTime(pYear, 5, 8),
    after(39),
    after(50),
    DateTime(pYear, 7, 14),
    DateTime(pYear, 8, 15),
    DateTime(pYear, 11),
    DateTime(pYear, 11, 11),
    DateTime(pYear, 12, 25),
  };
}

bool isBusinessDay(DateTime pDate) {
  final vDay = DateTime(pDate.year, pDate.month, pDate.day);

  return vDay.weekday <= DateTime.friday && !frenchHolidays(vDay.year).contains(vDay);
}

/// Le jour qui tombe [pCount] jours ouvrés après [pFrom] (le jour même ne compte pas).
DateTime addBusinessDays(DateTime pFrom, int pCount) {
  var vDay = DateTime(pFrom.year, pFrom.month, pFrom.day);
  var vLeft = pCount;
  while (vLeft > 0) {
    vDay = DateTime(vDay.year, vDay.month, vDay.day + 1);
    if (isBusinessDay(vDay)) {
      vLeft--;
    }
  }

  return vDay;
}
