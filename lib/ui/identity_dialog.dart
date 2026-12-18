import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/identity_documents.dart';
import 'paper_text.dart' show identityKindText;

/// Choix de l'utilisateur dans la fiche d'une pièce : la pièce, ou sa suppression.
typedef IdentityChoice = ({IdentityDocument? document, bool remove});

/// Saisie d'une pièce d'identité : type, précision libre et fin de validité (ou aucune). Jamais de
/// numéro de pièce : il n'a rien à faire dans l'appli.
Future<IdentityChoice?> askIdentity(
  BuildContext pContext,
  IdentityDocument pCurrent, {
  required bool pExisting,
  required DateTime pNow,
}) => showDialog<IdentityChoice>(
  context: pContext,
  builder: (_) => _IdentityDialog(current: pCurrent, existing: pExisting, now: pNow),
);

class _IdentityDialog extends StatefulWidget {
  const _IdentityDialog({required this.current, required this.existing, required this.now});

  final IdentityDocument current;
  final bool existing;
  final DateTime now;

  @override
  State<_IdentityDialog> createState() => _IdentityDialogState();
}

class _IdentityDialogState extends State<_IdentityDialog> {
  late var _kind = widget.current.kind;
  late var _expires = widget.current.expires;
  late final _label = TextEditingController(text: widget.current.label);

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final vPicked = await showDatePicker(
      context: context,
      initialDate: _expires ?? DateTime(widget.now.year + 10, widget.now.month, widget.now.day),
      firstDate: DateTime(1990),
      lastDate: DateTime(widget.now.year + 20),
      initialDatePickerMode: DatePickerMode.year,
    );
    if (vPicked != null) {
      setState(() => _expires = vPicked);
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vDate = DateFormat.yMMMd(Localizations.localeOf(pContext).toString());

    return AlertDialog(
      title: Text(widget.existing ? vTexts.identityEdit : vTexts.identityAdd),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButton<IdentityKind>(
              key: const Key('identity-kind'),
              isExpanded: true,
              value: _kind,
              items: [
                for (final vKind in IdentityKind.values)
                  DropdownMenuItem(value: vKind, child: Text(identityKindText(vTexts, vKind))),
              ],
              onChanged: (pKind) => setState(() => _kind = pKind ?? _kind),
            ),
            TextField(
              key: const Key('identity-label'),
              controller: _label,
              decoration: InputDecoration(labelText: vTexts.identityLabel),
            ),
            const SizedBox(height: 12),
            ListTile(
              key: const Key('identity-expires'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_outlined),
              title: Text(
                _expires == null
                    ? vTexts.identityNoEnd
                    : vTexts.identityExpiresOn(vDate.format(_expires!)),
              ),
              onTap: _pickDate,
            ),
            if (_expires != null)
              TextButton(
                key: const Key('identity-no-end'),
                onPressed: () => setState(() => _expires = null),
                child: Text(vTexts.identityClearEnd),
              ),
          ],
        ),
      ),
      actions: [
        if (widget.existing)
          TextButton(
            key: const Key('identity-remove'),
            onPressed: () => Navigator.pop(pContext, (document: null, remove: true)),
            child: Text(vTexts.identityRemove),
          ),
        TextButton(onPressed: () => Navigator.pop(pContext), child: Text(vTexts.papersCancel)),
        FilledButton(
          key: const Key('identity-save'),
          onPressed: () => Navigator.pop(pContext, (
            document: IdentityDocument(
              id: widget.current.id,
              folderId: widget.current.folderId,
              kind: _kind,
              expires: _expires,
              label: _label.text.trim(),
            ),
            remove: false,
          )),
          child: Text(vTexts.identitySave),
        ),
      ],
    );
  }
}
