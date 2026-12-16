/// Rappel de la déclaration des loyers : un entretien qui revient chaque année, calé sur la date
/// limite de la déclaration en ligne de la zone du foyer.
///
/// Les dates changent chaque année ; celles de 2026 (service-public.gouv.fr) tombaient un jeudi :
/// 21 mai (départements 01 à 19), 28 mai (20 à 54), 4 juin (55 et outre-mer). La règle suivie
/// reprend ce calendrier : premier jeudi à partir du 18 mai, puis une et deux semaines plus tard.
/// C'est une estimation, à vérifier chaque printemps sur impots.gouv.fr.
library;

import 'due.dart';
import 'item.dart';

/// Zone de la date limite, selon le numéro du département du foyer fiscal.
enum DeclarationZone {
  first,
  second,
  third;

  /// Zone d'un département (« 59 », « 2A », « 974 ») ; la troisième pour un texte inconnu.
  static DeclarationZone ofDepartment(String pDepartment) {
    final vCode = pDepartment.trim().toUpperCase();
    if (vCode == '2A' || vCode == '2B') {
      return DeclarationZone.second;
    }
    final vNumber = int.tryParse(vCode);
    if (vNumber == null || vNumber < 1) {
      return DeclarationZone.third;
    }
    if (vNumber <= 19) {
      return DeclarationZone.first;
    }

    return vNumber <= 54 ? DeclarationZone.second : DeclarationZone.third;
  }
}

/// Date limite estimée de la déclaration en ligne de [pYear] pour [pZone].
DateTime declarationDeadline(int pYear, DeclarationZone pZone) {
  var vDay = DateTime(pYear, 5, 18);
  while (vDay.weekday != DateTime.thursday) {
    vDay = DateTime(pYear, 5, vDay.day + 1);
  }

  return DateTime(pYear, 5, vDay.day + 7 * pZone.index);
}

/// Prochaine date limite à partir de [pNow] : celle de l'année, ou de l'an prochain si elle est
/// passée.
DateTime nextDeclarationDeadline(DateTime pNow, DeclarationZone pZone) {
  final vThisYear = declarationDeadline(pNow.year, pZone);

  return daysUntil(vThisYear, pNow) >= 0 ? vThisYear : declarationDeadline(pNow.year + 1, pZone);
}

/// L'élément du rappel : un entretien tous les 12 mois dont le dernier passage est placé un an
/// avant la prochaine date limite, pour que l'échéance tombe dessus ; prévenu 30 et 7 jours avant.
/// Marquer « fait » après avoir déclaré le recale sur l'année suivante.
JalonItem declarationReminder({
  required String pId,
  required String pName,
  required String pNote,
  required DateTime pNow,
  required DeclarationZone pZone,
}) {
  final vNext = nextDeclarationDeadline(pNow, pZone);

  return JalonItem(
    id: pId,
    family: DueFamily.upkeep,
    name: pName,
    note: pNote,
    everyMonths: 12,
    remindDays: const [30, 7],
    history: [DoneEntry(date: DateTime(vNext.year - 1, vNext.month, vNext.day))],
  );
}
