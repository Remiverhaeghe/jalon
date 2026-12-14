import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../state/settings_controller.dart';

/// Mot de bienvenue du premier lancement : trois lignes, à fermer une fois lues.
class HelpCard extends StatelessWidget {
  const HelpCard({super.key, required this.settings});

  final SettingsController settings;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return ListenableBuilder(
      listenable: settings,
      builder: (pBuilder, _) {
        if (settings.helpSeen) {
          return const SizedBox.shrink();
        }

        return Card(
          key: const Key('help-card'),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(vTexts.helpTitle, style: Theme.of(pContext).textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(vTexts.helpAdd),
                Text(vTexts.helpWheel),
                Text(vTexts.helpPrivacy),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    key: const Key('help-dismiss'),
                    onPressed: settings.setHelpSeen,
                    child: Text(vTexts.helpDismiss),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
