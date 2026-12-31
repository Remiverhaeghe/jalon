import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/child_prescriptions.dart';
import '../logic/prescription_reader.dart';

/// Ce que dit la fenêtre : le traitement, la durée d'une période, le nombre de renouvellements et
/// le jour où l'ordonnance a été établie (null : aujourd'hui).
class PrescriptionChoice {
  const PrescriptionChoice(this.label, this.months, this.renewals, this.start);

  final String label;
  final int months;
  final int renewals;
  final DateTime? start;
}

/// Lit le texte d'une photo d'ordonnance : appareil photo ou galerie.
typedef PrescriptionPhoto = Future<String?> Function(bool pCamera);

/// Demande le traitement, la durée et les renouvellements de l'ordonnance de [pChild], saisis ou lus
/// sur une photo quand [pReadPhoto] est donné ; null si on renonce.
Future<PrescriptionChoice?> askPrescriptionChoice(
  BuildContext pContext,
  String pChild, {
  PrescriptionPhoto? pReadPhoto,
  DateTime? pNow,
}) => showDialog<PrescriptionChoice>(
  context: pContext,
  builder: (pDialog) =>
      _PrescriptionDialog(child: pChild, readPhoto: pReadPhoto, now: pNow ?? DateTime.now()),
);

/// Demande le traitement (un mot suffit) et la durée de l'ordonnance de [pChild] ; null si on
/// renonce.
Future<(String, int)?> askPrescription(BuildContext pContext, String pChild) async {
  final vChoice = await askPrescriptionChoice(pContext, pChild);

  return vChoice == null ? null : (vChoice.label, vChoice.months);
}

class _PrescriptionDialog extends StatefulWidget {
  const _PrescriptionDialog({required this.child, required this.now, this.readPhoto});

  final String child;
  final DateTime now;
  final PrescriptionPhoto? readPhoto;

  @override
  State<_PrescriptionDialog> createState() => _PrescriptionDialogState();
}

class _PrescriptionDialogState extends State<_PrescriptionDialog> {
  final _label = TextEditingController();
  int _months = 3;
  int _renewals = 0;
  DateTime? _start;
  String? _note;

  Future<void> _read(bool pCamera) async {
    final vTexts = AppLocalizations.of(context);
    final vText = await widget.readPhoto!(pCamera);
    if (!mounted || vText == null) {
      return;
    }
    final vReading = readPrescription(vText, widget.now);
    setState(() {
      if (vReading.isEmpty) {
        _note = vTexts.prescriptionNotRead;

        return;
      }
      _note = vTexts.prescriptionRead;
      if (vReading.treatments.isNotEmpty) {
        _label.text = vReading.treatments.take(2).join(', ');
      }
      _months = vReading.months ?? _months;
      _renewals = vReading.renewals?.clamp(0, 12) ?? _renewals;
      _start = vReading.date;
    });
  }

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(
        widget.child == vTexts.profileMe
            ? vTexts.prescriptionTitleMe
            : vTexts.prescriptionTitleFor(widget.child),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.readPhoto != null)
              Row(
                children: [
                  IconButton.filledTonal(
                    key: const Key('prescription-camera'),
                    icon: const Icon(Icons.photo_camera_outlined),
                    tooltip: vTexts.prescriptionCamera,
                    onPressed: () => _read(true),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    key: const Key('prescription-gallery'),
                    icon: const Icon(Icons.photo_library_outlined),
                    tooltip: vTexts.prescriptionPick,
                    onPressed: () => _read(false),
                  ),
                ],
              ),
            if (_note != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_note!, key: const Key('prescription-note')),
              ),
            TextField(
              key: const Key('prescription-label'),
              controller: _label,
              decoration: InputDecoration(labelText: vTexts.prescriptionLabel),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            Text(vTexts.prescriptionDuration),
            Wrap(
              spacing: 8,
              children: [
                for (final vMonths in prescriptionMonths)
                  ChoiceChip(
                    key: Key('prescription-months-$vMonths'),
                    label: Text(vTexts.prescriptionMonths(vMonths)),
                    selected: _months == vMonths,
                    onSelected: (_) => setState(() => _months = vMonths),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(vTexts.prescriptionRenewals),
            Wrap(
              spacing: 8,
              children: [
                for (final vTimes in const [0, 1, 2, 3, 5])
                  ChoiceChip(
                    key: Key('prescription-renewals-$vTimes'),
                    label: Text(vTexts.prescriptionTimes(vTimes)),
                    selected: _renewals == vTimes,
                    onSelected: (_) => setState(() => _renewals = vTimes),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(pContext), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('prescription-ok'),
          onPressed: _label.text.trim().isEmpty
              ? null
              : () => Navigator.pop(
                  pContext,
                  PrescriptionChoice(_label.text.trim(), _months, _renewals, _start),
                ),
          child: Text(vTexts.prescriptionOk),
        ),
      ],
    );
  }
}
