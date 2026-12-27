import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/loans.dart';
import '../logic/money.dart';
import '../logic/profiles.dart';
import '../state/loans_store.dart';
import '../state/settings_controller.dart';
import 'figure_row.dart';
import 'loans_screen.dart';

/// Rangée des crédits : ce qui reste dû et ce qui part chaque mois, avec le bouton qui ouvre l'écran.
class StatementsLoansSection extends StatelessWidget {
  const StatementsLoansSection({super.key, required this.settings, required this.now});

  final SettingsController settings;
  final DateTime now;

  @override
  Widget build(BuildContext pContext) => ListenableBuilder(
    listenable: settings,
    builder: (pBuilder, _) {
      final vTexts = AppLocalizations.of(pContext);
      final vLanguage = Localizations.localeOf(pContext).languageCode;
      final vOpen = [
        for (final vOne in inView(settings.loans, settings.profileView, (pOne) => pOne.ownerId))
          if (!loanState(vOne, now).finished) vOne,
      ];
      final vRemaining = vOpen.fold(0, (pSum, pOne) => pSum + loanState(pOne, now).remainingCents);
      final vMonthly = vOpen.fold(0, (pSum, pOne) => pSum + pOne.paymentCents);

      return Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (vOpen.isNotEmpty)
              FigureRow(
                key: const Key('loans-summary'),
                figures: [
                  Figure(
                    label: vTexts.loansTitle,
                    value: formatMoney(vRemaining, pLanguage: vLanguage),
                  ),
                  Figure(
                    label: vTexts.figMonthly,
                    value: formatMoney(vMonthly, pLanguage: vLanguage),
                  ),
                ],
              ),
            OutlinedButton.icon(
              key: const Key('loans-open'),
              onPressed: () => Navigator.of(pContext).push(
                MaterialPageRoute<void>(
                  builder: (_) => LoansScreen(settings: settings, now: now),
                ),
              ),
              icon: const Icon(Icons.account_balance_outlined),
              label: Text(vTexts.loansOpen),
            ),
          ],
        ),
      );
    },
  );
}
