import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/meters.dart';

/// Nom d'un type de compteur.
String meterKindText(AppLocalizations pTexts, MeterKind pKind) => switch (pKind) {
  MeterKind.water => pTexts.meterWater,
  MeterKind.electricity => pTexts.meterElectricity,
  MeterKind.gas => pTexts.meterGas,
};

IconData meterIcon(MeterKind pKind) => switch (pKind) {
  MeterKind.water => Icons.water_drop_outlined,
  MeterKind.electricity => Icons.bolt_outlined,
  MeterKind.gas => Icons.local_fire_department_outlined,
};

/// Nouveau compteur : son type et une précision ; null si on renonce.
Future<(MeterKind, String)?> askMeter(BuildContext pContext) =>
    showDialog<(MeterKind, String)>(context: pContext, builder: (_) => const _MeterDialog());

class _MeterDialog extends StatefulWidget {
  const _MeterDialog();

  @override
  State<_MeterDialog> createState() => _MeterDialogState();
}

class _MeterDialogState extends State<_MeterDialog> {
  var _kind = MeterKind.water;
  final _label = TextEditingController();

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.meterAdd),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButton<MeterKind>(
            key: const Key('meter-kind'),
            isExpanded: true,
            value: _kind,
            items: [
              for (final vKind in MeterKind.values)
                DropdownMenuItem(value: vKind, child: Text(meterKindText(vTexts, vKind))),
            ],
            onChanged: (pKind) => setState(() => _kind = pKind ?? _kind),
          ),
          TextField(
            key: const Key('meter-label'),
            controller: _label,
            decoration: InputDecoration(labelText: vTexts.meterLabel),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(pContext), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('meter-save'),
          onPressed: () => Navigator.pop(pContext, (_kind, _label.text.trim())),
          child: Text(vTexts.meterSave),
        ),
      ],
    );
  }
}

/// Nouveau relevé : l'index lu et le jour ; null si on renonce.
/// [pReadPhoto] prend une photo du compteur et rend le texte lu dessus ; sans lui (version web),
/// pas de bouton photo.
Future<MeterReading?> askReading(
  BuildContext pContext,
  Meter pMeter,
  DateTime pToday, {
  Future<String?> Function()? pReadPhoto,
}) => showDialog<MeterReading>(
  context: pContext,
  builder: (_) => _ReadingDialog(meter: pMeter, today: pToday, readPhoto: pReadPhoto),
);

class _ReadingDialog extends StatefulWidget {
  const _ReadingDialog({required this.meter, required this.today, this.readPhoto});

  final Meter meter;
  final DateTime today;
  final Future<String?> Function()? readPhoto;

  @override
  State<_ReadingDialog> createState() => _ReadingDialogState();
}

class _ReadingDialogState extends State<_ReadingDialog> {
  late var _date = DateTime(widget.today.year, widget.today.month, widget.today.day);
  final _value = TextEditingController();

  double? get _parsed =>
      double.tryParse(_value.text.trim().replaceAll(' ', '').replaceAll(',', '.'));

  String? _photoMessage;

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  /// Photo du compteur : l'index lu remplit le champ, à vérifier avant d'enregistrer.
  Future<void> _fromPhoto(AppLocalizations pTexts) async {
    final vText = await widget.readPhoto!();
    if (!mounted || vText == null) {
      return;
    }
    final vIndex = meterIndexFromText(vText, pLast: widget.meter.last?.value);
    setState(() {
      if (vIndex == null) {
        _photoMessage = pTexts.meterPhotoNothing;
      } else {
        _value.text = vIndex.toString().replaceAll(RegExp(r'\.0$'), '');
        _photoMessage = pTexts.meterPhotoCheck;
      }
    });
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vDate = DateFormat.yMMMd(Localizations.localeOf(pContext).toString());

    return ListenableBuilder(
      listenable: _value,
      builder: (pContext, _) => AlertDialog(
        title: Text(vTexts.meterReadingAdd),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('reading-value'),
              controller: _value,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9., ]'))],
              decoration: InputDecoration(
                labelText: vTexts.meterIndex,
                suffixText: widget.meter.kind.unit,
                helperText: widget.meter.last == null
                    ? null
                    : vTexts.meterLastIndex(widget.meter.last!.value.toString()),
              ),
            ),
            if (widget.readPhoto != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const Key('reading-photo'),
                  onPressed: () => _fromPhoto(vTexts),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(vTexts.meterPhoto),
                ),
              ),
            if (_photoMessage case final vMessage?)
              Text(vMessage, key: const Key('reading-photo-message')),
            ListTile(
              key: const Key('reading-date'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_outlined),
              title: Text(vDate.format(_date)),
              onTap: () async {
                final vPicked = await showDatePicker(
                  context: pContext,
                  initialDate: _date,
                  firstDate: DateTime(2000),
                  lastDate: widget.today,
                );
                if (vPicked != null) {
                  setState(() => _date = vPicked);
                }
              },
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(pContext), child: Text(vTexts.cancel)),
          FilledButton(
            key: const Key('reading-save'),
            onPressed: _parsed == null
                ? null
                : () => Navigator.pop(pContext, MeterReading(date: _date, value: _parsed!)),
            child: Text(vTexts.meterSave),
          ),
        ],
      ),
    );
  }
}
