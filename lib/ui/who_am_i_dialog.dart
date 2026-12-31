import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../state/my_name_store.dart';
import '../state/settings_controller.dart';

/// Pose « Qui es-tu ? » une seule fois, à la première ouverture : la réponse est obligatoire, car
/// elle sert à reconnaître ses papiers parmi ceux des proches.
Future<void> askWhoAmI(BuildContext pContext, SettingsController pSettings) async {
  if (pSettings.myName != null) {
    return;
  }
  final vName = await showDialog<String>(
    context: pContext,
    barrierDismissible: false,
    builder: (_) => const _WhoAmIDialog(),
  );
  if (vName != null) {
    await pSettings.setMyName(vName);
  }
}

class _WhoAmIDialog extends StatefulWidget {
  const _WhoAmIDialog();

  @override
  State<_WhoAmIDialog> createState() => _WhoAmIDialogState();
}

class _WhoAmIDialogState extends State<_WhoAmIDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vFilled = _controller.text.trim().isNotEmpty;

    return PopScope(
      canPop: false,
      child: AlertDialog(
        icon: const Icon(Icons.person_outline),
        title: Text(vTexts.whoAmITitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(vTexts.whoAmIBody),
            const SizedBox(height: 16),
            TextField(
              key: const Key('who-am-i-name'),
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: vTexts.whoAmIField),
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
        actions: [
          FilledButton(
            key: const Key('who-am-i-save'),
            onPressed: vFilled ? () => Navigator.pop(pContext, _controller.text.trim()) : null,
            child: Text(vTexts.whoAmISave),
          ),
        ],
      ),
    );
  }
}
