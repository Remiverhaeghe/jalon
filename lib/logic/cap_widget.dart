/// Contenu de `cap.json`, lu par le widget Android : le cap du mois (ce qu'on peut encore dépenser
/// par jour). Le montant n'est écrit que pour le mois en cours et jamais quand les montants sont
/// masqués ; sinon le fichier ne porte que sa version, et le widget n'affiche pas de ligne.
library;

import 'month_cap.dart';

Map<String, Object?> capWidgetPayload(MonthCap? pCap, DateTime pNow, {required bool pHidden}) {
  final vCurrent = currentCap(pCap, pNow);
  if (vCurrent == null || pHidden) {
    return {'v': 1};
  }
  final vMonth = vCurrent.month.month.toString().padLeft(2, '0');

  return {
    'v': 1,
    'month': '${vCurrent.month.year}-$vMonth',
    'perDayCents': vCurrent.perDayCents,
    'daysLeft': vCurrent.daysLeft,
  };
}
