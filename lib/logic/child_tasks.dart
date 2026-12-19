/// Démarches administratives d'un enfant selon son âge : déclaration de naissance, Caf et mutuelle,
/// mode de garde, inscription à l'école, assurance scolaire, certificat de sport, carte d'identité.
/// Rappels seulement : les délais et pièces exacts sont ceux de service-public.fr.
library;

/// Une démarche connue.
enum ChildTask {
  birthDeclaration,
  familyBenefits,
  healthInsurance,
  childcare,
  schoolEnrolment,
  idCard,
  schoolInsurance,
  sportCertificate,
}

/// Une démarche et son jour conseillé ; null quand elle n'a pas de date précise.
class PlannedChildTask {
  const PlannedChildTask(this.task, this.due);

  final ChildTask task;
  final DateTime? due;
}

DateTime _day(DateTime pDate) => DateTime(pDate.year, pDate.month, pDate.day);

/// Prochain 1er septembre à partir de [pNow] (celui du jour compris).
DateTime nextSchoolYearStart(DateTime pNow) {
  final vThisYear = DateTime(pNow.year, 9);

  return _day(pNow).isAfter(vThisYear) ? DateTime(pNow.year + 1, 9) : vThisYear;
}

/// Démarches à proposer pour un enfant né le [pBirth] au jour [pNow] : celles de la naissance pendant
/// les trois premiers mois, la garde et l'école avant l'entrée en maternelle, puis les démarches de
/// chaque rentrée. Une démarche datée dont le jour est passé depuis plus de [pGraceDays] jours
/// n'est plus proposée.
List<PlannedChildTask> plannedChildTasks(DateTime pBirth, DateTime pNow, {int pGraceDays = 60}) {
  final vBirth = _day(pBirth);
  final vToday = _day(pNow);
  final vLimit = DateTime(vToday.year, vToday.month, vToday.day - pGraceDays);
  // Mois entiers écoulés depuis la naissance
  final vMonths =
      (vToday.year - vBirth.year) * 12 +
      vToday.month -
      vBirth.month -
      (vToday.day < vBirth.day ? 1 : 0);
  final vYears = vMonths ~/ 12;
  final rTasks = <PlannedChildTask>[];
  void add(ChildTask pTask, DateTime? pDue) {
    if (pDue == null || !pDue.isBefore(vLimit)) {
      rTasks.add(PlannedChildTask(pTask, pDue));
    }
  }

  if (vMonths < 3) {
    add(ChildTask.birthDeclaration, DateTime(vBirth.year, vBirth.month, vBirth.day + 5));
    add(ChildTask.familyBenefits, DateTime(vBirth.year, vBirth.month, vBirth.day + 30));
    add(ChildTask.healthInsurance, DateTime(vBirth.year, vBirth.month, vBirth.day + 30));
  }
  if (vYears < 3) {
    add(ChildTask.childcare, null);
    // Inscription à l'école : au printemps de l'année des 3 ans
    add(ChildTask.schoolEnrolment, DateTime(vBirth.year + 3, 4));
  }
  add(ChildTask.idCard, null);
  if (vYears >= 2) {
    add(ChildTask.schoolInsurance, nextSchoolYearStart(vToday));
  }
  if (vYears >= 5) {
    add(ChildTask.sportCertificate, nextSchoolYearStart(vToday));
  }

  return rTasks;
}
