import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';

/// « Ce que l'appli garde » : trois groupes courts, ce qui reste sur le téléphone, ce qui ne part
/// jamais et ce qui ne part que sur un geste. Aucun chiffre, aucune donnée lue.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vScheme = Theme.of(pContext).colorScheme;

    Widget group(Key pKey, IconData pIcon, Color pColor, String pTitle, List<String> pLines) =>
        Card(
          key: pKey,
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(pIcon, color: pColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(pTitle, style: Theme.of(pContext).textTheme.titleMedium),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                for (final vLine in pLines)
                  Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Text(vLine)),
              ],
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.privacyTitle)),
      body: ListView(
        children: [
          group(
            const Key('privacy-kept'),
            Icons.smartphone,
            vScheme.primary,
            vTexts.privacyKept,
            [vTexts.privacyKeptItems, vTexts.privacyKeptPapers, vTexts.privacyKeptSettings],
          ),
          group(
            const Key('privacy-never'),
            Icons.lock_outline,
            vScheme.error,
            vTexts.privacyNever,
            [vTexts.privacyNeverClear, vTexts.privacyNeverSecrets, vTexts.privacyNeverBalance],
          ),
          group(
            const Key('privacy-gesture'),
            Icons.touch_app_outlined,
            vScheme.tertiary,
            vTexts.privacyGesture,
            [vTexts.privacyGestureSend, vTexts.privacyGestureShare],
          ),
        ],
      ),
    );
  }
}
