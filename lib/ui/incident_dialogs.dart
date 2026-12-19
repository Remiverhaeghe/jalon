import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/incidents.dart';
import '../logic/money.dart';

/// Nom d'un type de sinistre.
String incidentKindText(AppLocalizations pTexts, IncidentKind pKind) => switch (pKind) {
  IncidentKind.general => pTexts.incidentKindGeneral,
  IncidentKind.theft => pTexts.incidentKindTheft,
  IncidentKind.naturalDisaster => pTexts.incidentKindDisaster,
};

/// Un sinistre à noter : ce qui s'est passé, le type, l'assureur.
typedef IncidentChoice = ({String title, IncidentKind kind, String insurer});

/// Demande un sinistre ; null quand on renonce ou que le titre est vide.
Future<IncidentChoice?> askIncident(BuildContext pContext) =>
    showDialog<IncidentChoice>(context: pContext, builder: (_) => const _IncidentDialog());

class _IncidentDialog extends StatefulWidget {
  const _IncidentDialog();

  @override
  State<_IncidentDialog> createState() => _IncidentDialogState();
}

class _IncidentDialogState extends State<_IncidentDialog> {
  final _title = TextEditingController();
  final _insurer = TextEditingController();
  var _kind = IncidentKind.general;

  @override
  void dispose() {
    _title.dispose();
    _insurer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.incidentAdd),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('incident-title'),
              controller: _title,
              decoration: InputDecoration(labelText: vTexts.incidentTitleField),
            ),
            TextField(
              key: const Key('incident-insurer'),
              controller: _insurer,
              decoration: InputDecoration(labelText: vTexts.incidentInsurerField),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final vKind in IncidentKind.values)
                  ChoiceChip(
                    key: Key('incident-kind-${vKind.name}'),
                    label: Text(incidentKindText(vTexts, vKind)),
                    selected: _kind == vKind,
                    onSelected: (_) => setState(() => _kind = vKind),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('incident-save'),
          onPressed: () {
            final vTitle = _title.text.trim();
            Navigator.of(pContext).pop(
              vTitle.isEmpty
                  ? null
                  : (title: vTitle, kind: _kind, insurer: _insurer.text.trim()),
            );
          },
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}

/// Demande l'indemnité reçue pour clore un sinistre : 0 si rien n'a été versé ; null quand on
/// renonce ou que la saisie est inutilisable.
Future<int?> askIncidentClose(BuildContext pContext) =>
    showDialog<int>(context: pContext, builder: (_) => const _CloseDialog());

class _CloseDialog extends StatefulWidget {
  const _CloseDialog();

  @override
  State<_CloseDialog> createState() => _CloseDialogState();
}

class _CloseDialogState extends State<_CloseDialog> {
  final _amount = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.incidentCloseTitle),
      content: TextField(
        key: const Key('incident-received'),
        controller: _amount,
        decoration: InputDecoration(labelText: vTexts.incidentReceivedField),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('incident-close-save'),
          onPressed: () =>
              Navigator.of(pContext).pop(_amount.text.trim().isEmpty ? 0 : parseCents(_amount.text)),
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}
