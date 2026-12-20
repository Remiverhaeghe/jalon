/// Jeu d'éléments fictifs pour découvrir l'appli sans rien saisir : un abonnement, un entretien et
/// une garantie, datés à partir de [pNow]. Jamais de donnée réelle.
library;

import 'due.dart';
import 'item.dart';

const demoIdPrefix = 'demo-';

List<JalonItem> demoItems(DateTime pNow) {
  final vToday = DateTime(pNow.year, pNow.month, pNow.day);

  return [
    JalonItem(
      id: '${demoIdPrefix}abo',
      family: DueFamily.subscription,
      name: 'Abonnement exemple',
      amountCents: 1299,
      period: BillingPeriod.monthly,
      renewal: vToday.add(const Duration(days: 12)),
    ),
    JalonItem(
      id: '${demoIdPrefix}assurance',
      family: DueFamily.subscription,
      name: 'Assurance exemple',
      amountCents: 24000,
      period: BillingPeriod.yearly,
      renewal: vToday.add(const Duration(days: 45)),
      noticeDays: 30,
    ),
    JalonItem(
      id: '${demoIdPrefix}entretien',
      family: DueFamily.upkeep,
      name: 'Entretien exemple',
      everyMonths: 12,
      history: [DoneEntry(date: DateTime(vToday.year, vToday.month - 11, vToday.day))],
    ),
    JalonItem(
      id: '${demoIdPrefix}garantie',
      family: DueFamily.warranty,
      name: 'Appareil exemple',
      purchased: DateTime(vToday.year - 1, vToday.month, vToday.day),
      warrantyMonths: 24,
    ),
  ];
}
