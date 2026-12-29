import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/bank_fees.dart';
import '../logic/money.dart';
import '../logic/statement.dart';
import '../logic/year_costs.dart';
import '../state/budget_alert_refresh.dart';
import '../state/holding_costs_store.dart';
import '../state/holdings_store.dart';
import '../state/loans_store.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';

/// « Ce que ça me coûte » : le total de l'année et trois parts (crédits, placements, banque), chacune
/// avec sa barre. Les frais bancaires viennent des relevés rangés ; sans relevé, la ligne dit 0.
class YearCostsScreen extends StatelessWidget {
  const YearCostsScreen({super.key, required this.settings, required this.now, this.papers});

  final SettingsController settings;
  final DateTime now;
  final PapersController? papers;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.yearCostsTitle(now.year))),
      body: FutureBuilder<List<StatementLine>>(
        future: papers == null ? Future.value(const []) : storedStatementLines(pPapers: papers!),
        builder: (pBuilder, pLines) {
          final vCosts = yearCosts(
            pLoans: settings.loans,
            pHoldings: settings.holdings,
            pCosts: settings.holdingCosts,
            pBankCents: bankFeesPerYear(
              pLines.data ?? const [],
              pOverrides: settings.statementRules,
            ),
            pYear: now.year,
          );
          final vBefore = yearCosts(
            pLoans: settings.loans,
            pHoldings: settings.holdings,
            pCosts: settings.holdingCosts,
            pBankCents: vCosts.bankCents,
            pYear: now.year - 1,
          );
          final vDelta = vCosts.totalCents - vBefore.totalCents;
          final vTotal = vCosts.totalCents;
          Widget part(String pKey, IconData pIcon, Color pColor, String pLabel, int pCents) {
            return ListTile(
              key: Key(pKey),
              leading: Icon(pIcon, color: pColor),
              title: Text(pLabel),
              subtitle: LinearProgressIndicator(
                value: vTotal <= 0 ? 0 : pCents / vTotal,
                color: pColor,
              ),
              trailing: Text(money(pCents), style: Theme.of(pContext).textTheme.titleMedium),
            );
          }

          final vYears = [
            for (var vYear = now.year - 3; vYear <= now.year; vYear++)
              (
                year: vYear,
                cents: yearCosts(
                  pLoans: settings.loans,
                  pHoldings: settings.holdings,
                  pCosts: settings.holdingCosts,
                  pBankCents: vCosts.bankCents,
                  pYear: vYear,
                ).totalCents,
              ),
          ];
          final vMax = vYears.fold(0, (pMax, pOne) => pOne.cents > pMax ? pOne.cents : pMax);

          return ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  money(vTotal),
                  key: const Key('year-costs-total'),
                  textAlign: TextAlign.center,
                  style: Theme.of(pContext).textTheme.displaySmall,
                ),
              ),
              if (vDelta != 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    vDelta > 0
                        ? vTexts.yearCostsMore(money(vDelta))
                        : vTexts.yearCostsLess(money(-vDelta)),
                    key: const Key('year-costs-delta'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: vDelta > 0 ? Colors.amber.shade600 : Colors.green.shade400,
                    ),
                  ),
                ),
              part(
                'year-costs-loans',
                Icons.home_work_outlined,
                Colors.red.shade300,
                vTexts.yearCostsLoans,
                vCosts.loansCents,
              ),
              part(
                'year-costs-invest',
                Icons.trending_up,
                Colors.blue.shade300,
                vTexts.yearCostsInvest,
                vCosts.investmentCents,
              ),
              part(
                'year-costs-bank',
                Icons.account_balance_outlined,
                Colors.amber.shade600,
                vTexts.yearCostsBank,
                vCosts.bankCents,
              ),
              if (vMax > 0) ...[
                const Divider(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Text(
                    vTexts.yearCostsHistory,
                    style: Theme.of(pContext).textTheme.titleSmall,
                  ),
                ),
                for (final vOne in vYears)
                  ListTile(
                    key: Key('year-costs-y-${vOne.year}'),
                    title: Text('${vOne.year}'),
                    subtitle: LinearProgressIndicator(value: vOne.cents / vMax),
                    trailing: Text(money(vOne.cents)),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}
