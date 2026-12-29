import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/car.dart';
import '../logic/money.dart';

/// Une voiture : nom, carburant, mise en circulation et dernier contrôle ; null si on annule.
Future<Car?> askCar(BuildContext pContext, {required String id, required DateTime now, Car? car}) =>
    showDialog<Car>(
      context: pContext,
      builder: (_) => _CarDialog(id: id, now: now, car: car),
    );

/// Un plein : compteur, litres et prix ; null si on annule ou si une valeur manque.
Future<FuelFill?> askFill(BuildContext pContext, {required DateTime now, int? lastKm}) =>
    showDialog<FuelFill>(
      context: pContext,
      builder: (_) => _FillDialog(now: now, lastKm: lastKm),
    );

class _CarDialog extends StatefulWidget {
  const _CarDialog({required this.id, required this.now, this.car});

  final String id;
  final DateTime now;
  final Car? car;

  @override
  State<_CarDialog> createState() => _CarDialogState();
}

class _CarDialogState extends State<_CarDialog> {
  late final _name = TextEditingController(text: widget.car?.name ?? '');
  late var _fuel = widget.car?.fuel ?? CarFuel.petrol;
  late var _first = widget.car?.firstRegistration ?? DateTime(widget.now.year - 4);
  late DateTime? _inspection = widget.car?.lastInspection;
  late final _value = TextEditingController(
    text: widget.car?.valueCents == null ? '' : (widget.car!.valueCents! / 100).toStringAsFixed(0),
  );

  @override
  void dispose() {
    _name.dispose();
    _value.dispose();
    super.dispose();
  }

  Future<DateTime?> _pick(DateTime pInitial) => showDatePicker(
    context: context,
    initialDate: pInitial,
    firstDate: DateTime(1950),
    lastDate: DateTime(widget.now.year + 1),
  );

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vDate = DateFormat.yMMMMd(Localizations.localeOf(pContext).toString());

    return AlertDialog(
      title: Text(vTexts.carAdd),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('car-name'),
              controller: _name,
              autofocus: true,
              decoration: InputDecoration(labelText: vTexts.carName),
            ),
            DropdownButtonFormField<CarFuel>(
              key: const Key('car-fuel'),
              initialValue: _fuel,
              decoration: InputDecoration(labelText: vTexts.carFuel),
              items: [
                for (final vFuel in CarFuel.values)
                  DropdownMenuItem(value: vFuel, child: Text(vTexts.carFuelName(vFuel.name))),
              ],
              onChanged: (pFuel) => setState(() => _fuel = pFuel ?? _fuel),
            ),
            TextField(
              key: const Key('car-value'),
              controller: _value,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: vTexts.carValue),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(vTexts.carFirstRegistration),
              subtitle: Text(vDate.format(_first)),
              onTap: () async {
                final vPicked = await _pick(_first);
                if (vPicked != null) {
                  setState(() => _first = vPicked);
                }
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(vTexts.carLastInspection),
              subtitle: Text(
                _inspection == null ? vTexts.carNoInspection : vDate.format(_inspection!),
              ),
              onTap: () async {
                final vPicked = await _pick(_inspection ?? widget.now);
                if (vPicked != null) {
                  setState(() => _inspection = vPicked);
                }
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(pContext), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('car-save'),
          onPressed: () {
            if (_name.text.trim().isEmpty) {
              return;
            }
            Navigator.pop(
              pContext,
              Car(
                id: widget.id,
                name: _name.text.trim(),
                fuel: _fuel,
                firstRegistration: _first,
                lastInspection: _inspection,
                tyresOn: widget.car?.tyresOn,
                tyresKm: widget.car?.tyresKm,
                ownerId: widget.car?.ownerId ?? '',
                valueCents: parseCents(_value.text),
                valueOn: parseCents(_value.text) == widget.car?.valueCents
                    ? widget.car?.valueOn
                    : DateTime(widget.now.year, widget.now.month, widget.now.day),
              ),
            );
          },
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}

class _FillDialog extends StatefulWidget {
  const _FillDialog({required this.now, this.lastKm});

  final DateTime now;
  final int? lastKm;

  @override
  State<_FillDialog> createState() => _FillDialogState();
}

class _FillDialogState extends State<_FillDialog> {
  final _km = TextEditingController();
  final _liters = TextEditingController();
  final _cost = TextEditingController();

  @override
  void dispose() {
    _km.dispose();
    _liters.dispose();
    _cost.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.carAddFill),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('fill-km'),
            controller: _km,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: vTexts.carFillKm,
              helperText: widget.lastKm == null ? null : vTexts.carFillLast(widget.lastKm!),
            ),
          ),
          TextField(
            key: const Key('fill-liters'),
            controller: _liters,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: vTexts.carFillLiters),
          ),
          TextField(
            key: const Key('fill-cost'),
            controller: _cost,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: vTexts.carFillCost),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(pContext), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('fill-save'),
          onPressed: () {
            final vKm = int.tryParse(_km.text.replaceAll(RegExp(r'\s'), ''));
            // Litres à deux décimales, lus comme un montant : « 42,5 » donne 4 250 cl
            final vCl = parseCents(_liters.text);
            final vCost = parseCents(_cost.text);
            if (vKm == null || vCl == null || vCost == null || vCl <= 0) {
              return;
            }
            Navigator.pop(
              pContext,
              FuelFill(date: widget.now, km: vKm, centiliters: vCl, costCents: vCost),
            );
          },
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}
