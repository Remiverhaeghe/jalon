import '../logic/car.dart';
import '../logic/car_paper_reader.dart';
import '../logic/net_worth.dart';
import '../logic/savings_statement_reader.dart';
import 'holdings_store.dart';
import 'settings_controller.dart';

bool _sameDay(DateTime pA, DateTime pB) =>
    pA.year == pB.year && pA.month == pB.month && pA.day == pB.day;

/// Reprend une carte grise ou un contrôle technique dans les voitures de [pOwnerId] : une carte
/// grise d'une voiture inconnue la crée quand la personne n'en a aucune, un contrôle technique plus
/// récent met à jour le dernier contrôle de la voiture (l'unique voiture, ou celle de la même
/// première immatriculation). Rien n'est écrasé ; rend vrai si quelque chose a changé.
Future<bool> fillCar(
  SettingsController pSettings,
  CarPaper pRead,
  String pOwnerId,
  String pNewId,
  List<Future<void> Function()>? pUndo,
) async {
  final vAll = pSettings.cars;
  final vMine = [
    for (final vCar in vAll)
      if (vCar.ownerId == pOwnerId) vCar,
  ];
  final vFirst = pRead.firstRegistration;
  Car? vTarget = vFirst == null
      ? null
      : vMine.where((pCar) => _sameDay(pCar.firstRegistration, vFirst)).firstOrNull;
  if (vTarget == null &&
      vFirst != null &&
      vMine.isEmpty &&
      pRead.fuel != null &&
      pRead.name.isNotEmpty) {
    final vNew = Car(
      id: pNewId,
      name: pRead.name,
      fuel: pRead.fuel!,
      firstRegistration: vFirst,
      lastInspection: pRead.inspectionOn,
      ownerId: pOwnerId,
    );
    await pSettings.setCars([...vAll, vNew]);
    pUndo?.add(() => pSettings.setCars(vAll));

    return true;
  }
  vTarget ??= vMine.length == 1 ? vMine.single : null;
  final vInspection = pRead.inspectionOn;
  if (vTarget == null ||
      vInspection == null ||
      (vTarget.lastInspection != null && !vInspection.isAfter(vTarget.lastInspection!))) {
    return false;
  }
  final vUpdated = vTarget.copyWith(lastInspection: vInspection);
  await pSettings.setCars([
    for (final vCar in vAll)
      if (vCar.id != vUpdated.id) vCar,
    vUpdated,
  ]);
  pUndo?.add(() => pSettings.setCars(vAll));

  return true;
}

/// Reprend la valeur d'un relevé de PEA, compte-titres, PEE, PERCO ou PER dans le patrimoine de
/// [pOwnerId] : le placement du même produit est mis à jour (sauf si le relevé est plus ancien que
/// la dernière valeur), sinon il est créé. Rend vrai si quelque chose a changé.
Future<bool> fillSavings(
  SettingsController pSettings,
  SavingsStatement pRead,
  String pOwnerId,
  String pNewId,
  DateTime pNow,
  List<Future<void> Function()>? pUndo,
) async {
  final vDay = pRead.asOf ?? pNow;
  final vOld = pSettings.holdings
      .where(
        (pOne) => pOne.ownerId == pOwnerId && pOne.name == pRead.plan && pOne.place == pRead.place,
      )
      .firstOrNull;
  if (vOld != null) {
    final vSeen = vOld.updatedOn;
    if (vOld.cents == pRead.cents || (vSeen != null && vDay.isBefore(vSeen))) {
      return false;
    }
    await pSettings.setHolding(vOld.withCents(pRead.cents, vDay));
    pUndo?.add(() => pSettings.setHolding(vOld));

    return true;
  }
  final vNew = Holding(
    id: pNewId,
    name: pRead.plan,
    kind: pRead.plan == 'CTO' ? HoldingKind.available : HoldingKind.blocked,
    cents: pRead.cents,
    ownerId: pOwnerId,
    place: pRead.place,
    updatedOn: DateTime(vDay.year, vDay.month, vDay.day),
  );
  await pSettings.setHolding(vNew);
  pUndo?.add(() => pSettings.removeHolding(vNew.id));

  return true;
}
