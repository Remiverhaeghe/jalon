import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/child_prescriptions.dart';

/// Demande le traitement (un mot suffit) et la durée de l'ordonnance de [pChild] ; null si on
/// renonce.
Future<(String, int)?> askPrescription(BuildContext pContext, String pChild) =>
    showDialog<(String, int)>(
      context: pContext,
      builder: (pDialog) => _PrescriptionDialog(child: pChild),
    );

class _PrescriptionDialog extends StatefulWidget {
  const _PrescriptionDialog({required this.child});

  final String child;

  @override
  State<_PrescriptionDialog> createState() => _PrescriptionDialogState();
}

class _PrescriptionDialogState extends State<_PrescriptionDialog> {
  final _label = TextEditingController();
  int _months = 3;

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
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(pContext), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('prescription-ok'),
          onPressed: _label.text.trim().isEmpty
              ? null
              : () => Navigator.pop(pContext, (_label.text.trim(), _months)),
          child: Text(vTexts.prescriptionOk),
        ),
      ],
    );
  }
}
