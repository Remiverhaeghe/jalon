import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../state/settings_controller.dart';
import '../state/statements_lock_store.dart';

/// Feuille du verrou : définir, changer ou retirer le code d'ouverture.
Future<void> showSecuritySheet(BuildContext pContext, SettingsController pSettings) =>
    showModalBottomSheet<void>(
      context: pContext,
      isScrollControlled: true,
      builder: (pSheet) => SafeArea(
        child: ListenableBuilder(
          listenable: pSettings,
          builder: (pBuilder, _) {
            final vTexts = AppLocalizations.of(pSheet);

            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(vTexts.lockSetup, style: Theme.of(pSheet).textTheme.titleMedium),
                  ),
                  ListTile(
                    key: const Key('pin-set'),
                    leading: const Icon(Icons.lock_outline),
                    title: Text(pSettings.hasPin ? vTexts.lockChange : vTexts.lockSet),
                    onTap: () => _askNewPin(pSheet, pSettings),
                  ),
                  if (pSettings.hasPin)
                    ListTile(
                      key: const Key('pin-clear'),
                      leading: const Icon(Icons.lock_open),
                      title: Text(vTexts.lockRemove),
                      onTap: () => _askCurrentPin(pSheet, pSettings),
                    ),
                  if (pSettings.hasPin)
                    ListTile(
                      key: const Key('lock-delay'),
                      leading: const Icon(Icons.timer_outlined),
                      title: Text(vTexts.lockDelay),
                      trailing: DropdownButton<int>(
                        value: pSettings.lockMinutes,
                        onChanged: (pValue) => pSettings.setLockMinutes(pValue ?? 1),
                        items: [
                          for (final vMinutes in lockDelays)
                            DropdownMenuItem(
                              value: vMinutes,
                              child: Text(
                                vMinutes == 0
                                    ? vTexts.lockDelayNow
                                    : vTexts.lockDelayMinutes(vMinutes),
                              ),
                            ),
                        ],
                      ),
                    ),
                  if (pSettings.hasPin && pSettings.fingerprintAvailable)
                    SwitchListTile(
                      key: const Key('fingerprint-switch'),
                      secondary: const Icon(Icons.fingerprint),
                      title: Text(vTexts.lockFingerprint),
                      subtitle: Text(vTexts.lockFingerprintHint),
                      value: pSettings.fingerprintOn,
                      onChanged: (pOn) =>
                          pSettings.setFingerprint(pOn, vTexts.lockFingerprintReason),
                    ),
                  if (pSettings.hasPin)
                    SwitchListTile(
                      key: const Key('lock-statements-switch'),
                      secondary: const Icon(Icons.lock_person_outlined),
                      title: Text(vTexts.lockStatements),
                      subtitle: Text(vTexts.lockStatementsHint),
                      value: pSettings.lockStatements,
                      onChanged: (pOn) => pSettings.setLockStatements(pOn: pOn),
                    ),
                  SwitchListTile(
                    key: const Key('hide-amounts-switch'),
                    secondary: const Icon(Icons.visibility_off_outlined),
                    title: Text(vTexts.hideAmounts),
                    subtitle: Text(vTexts.hideAmountsHint),
                    value: pSettings.amountsHidden,
                    onChanged: (pOn) => pSettings.setAmountsHidden(pOn: pOn),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );

Future<void> _askNewPin(BuildContext pContext, SettingsController pSettings) async {
  final vTexts = AppLocalizations.of(pContext);
  final vFirst = TextEditingController();
  final vSecond = TextEditingController();
  String? vError;
  await showDialog<void>(
    context: pContext,
    builder: (pDialog) => StatefulBuilder(
      builder: (pBuilder, pSet) => AlertDialog(
        title: Text(vTexts.lockSet),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('pin-new'),
              controller: vFirst,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 8,
              decoration: InputDecoration(labelText: vTexts.lockNewPin, counterText: ''),
            ),
            TextField(
              key: const Key('pin-confirm'),
              controller: vSecond,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 8,
              decoration: InputDecoration(labelText: vTexts.lockConfirmPin, counterText: ''),
            ),
            if (vError != null) Text(vError!, key: const Key('pin-error')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(pDialog), child: Text(vTexts.papersCancel)),
          FilledButton(
            key: const Key('pin-save'),
            onPressed: () async {
              final vNavigator = Navigator.of(pDialog);
              if (vFirst.text != vSecond.text) {
                pSet(() => vError = vTexts.lockMismatch);

                return;
              }
              if (await pSettings.setPin(vFirst.text)) {
                vNavigator.pop();
              } else {
                pSet(() => vError = vTexts.lockInvalid);
              }
            },
            child: Text(vTexts.papersSave),
          ),
        ],
      ),
    ),
  );
}

Future<void> _askCurrentPin(BuildContext pContext, SettingsController pSettings) async {
  final vTexts = AppLocalizations.of(pContext);
  final vController = TextEditingController();
  String? vError;
  await showDialog<void>(
    context: pContext,
    builder: (pDialog) => StatefulBuilder(
      builder: (pBuilder, pSet) => AlertDialog(
        title: Text(vTexts.lockRemove),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('pin-current'),
              controller: vController,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 8,
              decoration: InputDecoration(labelText: vTexts.lockPin, counterText: ''),
            ),
            if (vError != null) Text(vError!, key: const Key('pin-error')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(pDialog), child: Text(vTexts.papersCancel)),
          FilledButton(
            key: const Key('pin-remove-ok'),
            onPressed: () async {
              final vNavigator = Navigator.of(pDialog);
              final vResult = await pSettings.tryPin(vController.text);
              if (vResult == PinResult.ok) {
                await pSettings.clearPin();
                vNavigator.pop();
              } else {
                pSet(() => vError = vTexts.lockWrong);
              }
            },
            child: Text(vTexts.lockRemove),
          ),
        ],
      ),
    ),
  );
}
