import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/loans.dart';
import '../logic/money.dart';
import '../logic/net_worth.dart';
import '../logic/profiles.dart';
import '../state/holdings_store.dart';
import '../state/loans_store.dart';
import '../state/settings_controller.dart';
import '../storage/file_sharer.dart';
import 'figure_row.dart';
import 'holdings_screen.dart';
import 'income_tax_screen.dart';
import 'retirement_screen.dart';

/// Rangée du patrimoine : le total et le net après crédits, avec le bouton qui ouvre l'écran.
class StatementsHoldingsSection extends StatelessWidget {
  const StatementsHoldingsSection({
    super.key,
    required this.settings,
    required this.now,
    this.sharer,
  });

  final SettingsController settings;
  final DateTime now;
  final FileSharer? sharer;

  @override
  Widget build(BuildContext pContext) => ListenableBuilder(
    listenable: settings,
    builder: (pBuilder, _) {
      final vTexts = AppLocalizations.of(pContext);
      final vLanguage = Localizations.localeOf(pContext).languageCode;
      final vAll = inView(settings.holdings, settings.profileView, (pOne) => pOne.ownerId);
      final vDebt = inView(
        settings.loans,
        settings.profileView,
        (pOne) => pOne.ownerId,
      ).fold(0, (pSum, pOne) => pSum + loanState(pOne, now).remainingCents);
      final vWorth = netWorthOf(vAll, pDebtCents: vDebt);

      return Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (vAll.isNotEmpty)
              FigureRow(
                key: const Key('holdings-home-summary'),
                figures: [
                  Figure(
                    label: vTexts.holdingsTotal,
                    value: formatMoney(vWorth.totalCents, pLanguage: vLanguage),
                  ),
                  Figure(
                    label: vTexts.holdingsNet,
                    value: formatMoney(vWorth.netCents, pLanguage: vLanguage),
                  ),
                ],
              ),
            OutlinedButton.icon(
              key: const Key('holdings-open'),
              onPressed: () => Navigator.of(pContext).push(
                MaterialPageRoute<void>(
                  builder: (_) => HoldingsScreen(settings: settings, now: now, sharer: sharer),
                ),
              ),
              icon: const Icon(Icons.savings_outlined),
              label: Text(vTexts.holdingsOpen),
            ),
            OutlinedButton.icon(
              key: const Key('tax-open'),
              onPressed: () => Navigator.of(
                pContext,
              ).push(MaterialPageRoute<void>(builder: (_) => IncomeTaxScreen(settings: settings))),
              icon: const Icon(Icons.receipt_long_outlined),
              label: Text(vTexts.incomeTaxOpen),
            ),
            OutlinedButton.icon(
              key: const Key('retirement-open'),
              onPressed: () => Navigator.of(
                pContext,
              ).push(MaterialPageRoute<void>(builder: (_) => RetirementScreen(settings: settings))),
              icon: const Icon(Icons.beach_access_outlined),
              label: Text(vTexts.retirementOpen),
            ),
          ],
        ),
      );
    },
  );
}
