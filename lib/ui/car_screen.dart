import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/profiles.dart';
import '../logic/car.dart';
import '../logic/car_value.dart';
import '../logic/due.dart';
import '../logic/item.dart';
import '../logic/money.dart';
import '../state/items_controller.dart';
import '../state/settings_controller.dart';
import 'car_dialogs.dart';
import 'key_tiles.dart';
import 'theme.dart';
import 'expandable_text.dart';

/// Voitures du foyer : vignette Crit'Air, prochain contrôle technique à poser dans les échéances,
/// pneus à regarder, carnet de pleins avec la consommation et le coût du carburant au kilomètre.
class CarScreen extends StatelessWidget {
  const CarScreen({super.key, required this.settings, required this.items});

  final SettingsController settings;
  final ItemsController items;

  Future<void> _save(Car pCar) => settings.setCars([
    for (final vCar in settings.cars)
      if (vCar.id != pCar.id) vCar,
    pCar,
  ]);

  Future<void> _addCar(BuildContext pContext) async {
    final vCar = await askCar(pContext, id: items.newId(), now: items.now);
    if (vCar != null) {
      await _save(vCar.copyWith(ownerId: ownerForNew(settings.profileView)));
    }
  }

  Future<void> _addFill(BuildContext pContext, Car pCar) async {
    final vFill = await askFill(pContext, now: items.now, lastKm: lastKm(pCar));
    if (vFill != null) {
      await _save(pCar.copyWith(fills: [...pCar.fills, vFill]));
    }
  }

  /// Pose le contrôle technique dans les échéances : un entretien tous les 2 ans calé sur la date
  /// limite, prévenu 60 et 15 jours avant.
  Future<void> _addInspection(BuildContext pContext, AppLocalizations pTexts, Car pCar) async {
    final vMessenger = ScaffoldMessenger.of(pContext);
    final vName = pTexts.carInspectionItem(pCar.name);
    if (items.allItems.any((pItem) => pItem.name == vName)) {
      vMessenger.showSnackBar(SnackBar(content: Text(pTexts.carAlready(vName))));

      return;
    }
    final vNext = nextInspection(pCar);
    await items.save(
      JalonItem(
        id: items.newId(),
        family: DueFamily.upkeep,
        name: vName,
        group: pCar.name,
        everyMonths: 24,
        remindDays: const [60, 15],
        history: [DoneEntry(date: DateTime(vNext.year - 2, vNext.month, vNext.day))],
      ),
    );
    vMessenger.showSnackBar(SnackBar(content: Text(pTexts.carAdded(vName))));
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.carTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('car-add'),
        onPressed: () => _addCar(pContext),
        icon: const Icon(Icons.directions_car_outlined),
        label: Text(vTexts.carAdd),
      ),
      body: ListenableBuilder(
        listenable: settings,
        builder: (pBuilder, _) {
          final vCars = inView(settings.cars, settings.profileView, (pCar) => pCar.ownerId);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              if (vCars.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: ExpandableText(vTexts.carNone, textAlign: TextAlign.center),
                ),
              for (final vCar in vCars) _carCard(pBuilder, vTexts, vCar),
            ],
          );
        },
      ),
    );
  }

  Widget _carCard(BuildContext pContext, AppLocalizations pTexts, Car pCar) {
    final vColors = JalonColors.of(pContext);
    final vLocale = Localizations.localeOf(pContext);
    final vDate = DateFormat.yMMMMd(vLocale.toString());
    String money(int pCents) => formatMoney(pCents, pLanguage: vLocale.languageCode);
    final vCritAir = critAir(pCar.fuel, pCar.firstRegistration);
    final vInspection = nextInspection(pCar);
    final vLate = vInspection.isBefore(items.now);
    final vStats = fuelStats(pCar);
    final vTotal = totalCostPerKm(pCar, items.items);
    final vNumber = NumberFormat('0.0', vLocale.toString());
    final vWorth = carWorth(pCar, items.items, items.now);

    return Card(
      key: Key('car-${pCar.id}'),
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(pCar.name, style: Theme.of(pContext).textTheme.titleMedium),
            const SizedBox(height: 8),
            KeyTileGrid(
              tiles: [
                KeyTile(
                  icon: Icons.eco_outlined,
                  label: pTexts.carCritAir,
                  value: vCritAir == null ? pTexts.carCritAirNone : '$vCritAir',
                  detail: pTexts.carFuelName(pCar.fuel.name),
                  color: vColors.upkeep,
                  valueKey: Key('car-critair-${pCar.id}'),
                ),
                KeyTile(
                  icon: Icons.fact_check_outlined,
                  label: pTexts.carInspection,
                  value: vDate.format(vInspection),
                  detail: vLate
                      ? pTexts.carInspectionLate
                      : pTexts.carInspectionPrice(money(inspectionPriceCents)),
                  color: vLate ? Theme.of(pContext).colorScheme.error : vColors.subscription,
                  valueKey: Key('car-inspection-${pCar.id}'),
                ),
                if (vStats != null) ...[
                  KeyTile(
                    icon: Icons.local_gas_station_outlined,
                    label: pTexts.carConsumption,
                    value: pTexts.carPer100(vNumber.format(vStats.litersPer100)),
                    detail: pTexts.carOverKm(vStats.km),
                    color: vColors.warranty,
                    valueKey: Key('car-consumption-${pCar.id}'),
                  ),
                  KeyTile(
                    icon: Icons.route_outlined,
                    label: pTexts.carCostPerKm,
                    value: money(vStats.centsPerKm),
                    color: vColors.muted,
                    valueKey: Key('car-costkm-${pCar.id}'),
                  ),
                  if (vTotal != null)
                    KeyTile(
                      icon: Icons.account_balance_wallet_outlined,
                      label: pTexts.carTotalCostPerKm,
                      value: money(vTotal.centsPerKm),
                      detail: pTexts.carTotalDetail(money(vTotal.upkeepCents)),
                      color: vColors.muted,
                      valueKey: Key('car-totalkm-${pCar.id}'),
                    ),
                ],
              ],
            ),
            if (vWorth != null)
              ListTile(
                key: Key('car-worth-${pCar.id}'),
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.traffic,
                  color: switch (vWorth.level) {
                    CarWorth.fine => vColors.subscription,
                    CarWorth.watch => vColors.warranty,
                    CarWorth.over => Theme.of(pContext).colorScheme.error,
                  },
                ),
                title: Text(
                  pTexts.carWorth(
                    money(vWorth.yearlyCents),
                    money(pCar.valueCents ?? 0),
                    vWorth.level.name,
                  ),
                ),
              ),
            if (carValueStale(pCar, items.now))
              ListTile(
                key: Key('car-value-stale-${pCar.id}'),
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.update, color: vColors.warranty),
                title: Text(pTexts.carValueStale),
                subtitle: const Text(carQuoteAddress),
                trailing: IconButton(
                  key: Key('car-value-copy-${pCar.id}'),
                  tooltip: pTexts.carValueCopy,
                  icon: const Icon(Icons.copy_outlined),
                  onPressed: () => Clipboard.setData(const ClipboardData(text: carQuoteAddress)),
                ),
              ),
            if (tyresDue(pCar, items.now))
              ListTile(
                key: Key('car-tyres-${pCar.id}'),
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.tire_repair, color: Theme.of(pContext).colorScheme.error),
                title: Text(pTexts.carTyresDue),
              ),
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  key: Key('car-fill-${pCar.id}'),
                  onPressed: () => _addFill(pContext, pCar),
                  icon: const Icon(Icons.local_gas_station_outlined),
                  label: Text(pTexts.carAddFill),
                ),
                TextButton.icon(
                  key: Key('car-ct-${pCar.id}'),
                  onPressed: () => _addInspection(pContext, pTexts, pCar),
                  icon: const Icon(Icons.alarm_add_outlined),
                  label: Text(pTexts.carInspectionAdd),
                ),
                TextButton.icon(
                  key: Key('car-edit-${pCar.id}'),
                  onPressed: () async {
                    final vCar = await askCar(pContext, id: pCar.id, now: items.now, car: pCar);
                    if (vCar != null) {
                      await _save(vCar.copyWith(fills: pCar.fills));
                    }
                  },
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(pTexts.carEdit),
                ),
              ],
            ),
            ExpandableText(pTexts.carRulesHint, style: Theme.of(pContext).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
