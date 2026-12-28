import 'car.dart';
import 'due.dart';
import 'item.dart';
import 'money.dart';

/// Ce que la voiture coûte à garder par rapport à ce qu'elle vaut.
enum CarWorth { fine, watch, over }

/// Coût annuel de garder la voiture : les contrats du groupe qui porte son nom (assurance, par
/// exemple) et le coût moyen de ses entretiens ramené à un an, avec le niveau par rapport à sa
/// valeur : « à regarder » dès la moitié, « au-delà » quand l'année coûte plus que la voiture.
/// Null sans valeur donnée ou sans coût connu.
({int yearlyCents, CarWorth level})? carWorth(Car pCar, Iterable<JalonItem> pItems, DateTime pNow) {
  final vValue = pCar.valueCents;
  if (vValue == null || vValue <= 0) {
    return null;
  }
  final vInGroup = [
    for (final vItem in pItems)
      if (vItem.group == pCar.name) vItem,
  ];
  final vYearly = yearlyCents(vInGroup, pNow: pNow) + upkeepYearlyCents(vInGroup);
  if (vYearly <= 0) {
    return null;
  }
  final vLevel = vYearly >= vValue
      ? CarWorth.over
      : vYearly * 2 >= vValue
      ? CarWorth.watch
      : CarWorth.fine;

  return (yearlyCents: vYearly, level: vLevel);
}
