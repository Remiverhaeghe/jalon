import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/advances.dart';
import '../logic/money.dart';
import '../logic/profiles.dart';
import '../state/advances_store.dart';
import '../state/settings_controller.dart';
import 'advances_screen.dart';
import 'figure_row.dart';

/// Rangée des avances entre proches : le solde en un coup d'œil et le bouton qui ouvre l'écran.
class StatementsAdvancesSection extends StatelessWidget {
  const StatementsAdvancesSection({super.key, required this.settings, required this.now});

  final SettingsController settings;
  final DateTime now;

  @override
  Widget build(BuildContext pContext) => ListenableBuilder(
    listenable: settings,
    builder: (pBuilder, _) {
      final vTexts = AppLocalizations.of(pContext);
      final vLanguage = Localizations.localeOf(pContext).languageCode;
      final vAll = inView(settings.advances, settings.profileView, (pOne) => pOne.ownerId);
      final vBalance = advanceBalance(vAll, now);

      return Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (vAll.any((pOne) => !pOne.settled))
              FigureRow(
                key: const Key('advances-summary'),
                figures: [
                  Figure(
                    label: vTexts.advancesOwedToMe,
                    value: formatMoney(vBalance.owedToMeCents, pLanguage: vLanguage),
                  ),
                  Figure(
                    label: vTexts.advancesIOwe,
                    value: formatMoney(vBalance.iOweCents, pLanguage: vLanguage),
                  ),
                ],
              ),
            OutlinedButton.icon(
              key: const Key('advances-open'),
              onPressed: () => Navigator.of(pContext).push(
                MaterialPageRoute<void>(
                  builder: (_) => AdvancesScreen(settings: settings, now: now),
                ),
              ),
              icon: const Icon(Icons.swap_horiz),
              label: Text(vTexts.advancesOpen),
            ),
          ],
        ),
      );
    },
  );
}
