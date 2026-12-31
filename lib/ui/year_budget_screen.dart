import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/due.dart';
import '../logic/money.dart';
import '../logic/tax_installment.dart';
import '../logic/year_budget.dart';
import '../state/items_controller.dart';
import '../state/settings_controller.dart';
import '../state/tax_notice_settings.dart';
import 'borne_mark.dart';
import 'installment_dialog.dart';
import 'figure_row.dart';

/// Les grosses dépenses d'une année, mois par mois, et ce qu'il faut mettre de côté chaque mois
/// pour les couvrir.
class YearBudgetScreen extends StatefulWidget {
  const YearBudgetScreen({super.key, required this.items, this.settings, this.readPhoto});

  final ItemsController items;

  /// Réglages où se trouvent les logements loués, pour leur taxe foncière.
  final SettingsController? settings;

  /// Photo de l'avis d'impôt lue sur le téléphone, pour en tirer le taux ; absente sur le web.
  final Future<String?> Function()? readPhoto;

  @override
  State<YearBudgetScreen> createState() => _YearBudgetScreenState();
}

class _YearBudgetScreenState extends State<YearBudgetScreen> {
  late int _year = widget.items.now.year;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vDay = DateFormat.MMMd(vLanguage);
    final vMonth = DateFormat.MMMM(vLanguage);
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.yearBudgetTitle)),
      body: ListenableBuilder(
        listenable: Listenable.merge([widget.items, ?widget.settings]),
        builder: (pContext, _) {
          final vExpenses = bigExpensesOfYear(
            widget.items.items,
            _year,
            pRental: widget.settings?.rental,
            pInstallmentCents: widget.settings?.taxInstallmentCents ?? 0,
          );
          final vProvision = provisionFor(vExpenses, _year, widget.items.now);
          final vTotals = monthTotals(vExpenses);

          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 32),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    key: const Key('budget-previous'),
                    tooltip: vTexts.receiptsPreviousYear,
                    icon: const Icon(Icons.skip_previous),
                    onPressed: () => setState(() => _year--),
                  ),
                  Text(
                    vTexts.receiptsOfYear(_year),
                    style: Theme.of(pContext).textTheme.titleMedium,
                  ),
                  IconButton(
                    key: const Key('budget-next'),
                    tooltip: vTexts.receiptsNextYear,
                    icon: const Icon(Icons.skip_next),
                    onPressed: () => setState(() => _year++),
                  ),
                ],
              ),
              if (widget.settings case final SettingsController vSettings)
                ListTile(
                  key: const Key('budget-installment'),
                  dense: true,
                  leading: const Icon(Icons.account_balance_outlined),
                  title: Text(vTexts.yearBudgetInstallment),
                  subtitle: Text(
                    [
                      vSettings.taxInstallmentCents == 0
                          ? vTexts.yearBudgetInstallmentNone
                          : money(vSettings.taxInstallmentCents),
                      if (vSettings.taxIncomeCents > 0 && vSettings.taxParts > 0)
                        vTexts.yearBudgetNoticeFigures(
                          money(vSettings.taxIncomeCents),
                          vSettings.taxParts.toString().replaceAll('.', ','),
                        ),
                    ].join('\n'),
                  ),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () async {
                    final vChoice = await askInstallment(
                      pContext,
                      pCents: vSettings.taxInstallmentCents,
                      pRate: vSettings.taxRatePercent,
                      pSpouseRate: vSettings.taxRateSpousePercent,
                      pSpouseShare: vSettings.taxSpouseSharePercent,
                      pIncomeCents: vSettings.taxIncomeCents,
                      pParts: vSettings.taxParts,
                      pReadPhoto: widget.readPhoto,
                      pBaseCents: rentalTaxableBase(
                        vSettings.rental,
                        referenceYear(vSettings.rental, widget.items.now.year),
                      ),
                    );
                    if (vChoice != null) {
                      await vSettings.setTaxRatePercent(vChoice.rate);
                      await vSettings.setTaxSpouse(
                        pRate: vChoice.spouseRate,
                        pSharePercent: vChoice.spouseShare,
                      );
                      await vSettings.setTaxNotice(
                        pIncomeCents: vChoice.incomeCents,
                        pParts: vChoice.parts,
                      );
                      await vSettings.setTaxInstallmentCents(vChoice.cents);
                    }
                  },
                ),
              if (vExpenses.isEmpty)
                EmptyNote(
                  text: vTexts.yearBudgetEmpty,
                  icon: Icons.event_note_outlined,
                  family: DueFamily.subscription,
                )
              else ...[
                FigureRow(
                  key: const Key('budget-total'),
                  figures: [
                    Figure(label: vTexts.figBigExpenses, value: money(vProvision.totalCents)),
                    Figure(label: vTexts.figMonthly, value: money(vProvision.monthlyCents)),
                  ],
                ),
                if (vProvision.monthsLeft > 0 && vProvision.remainingCents > 0)
                  FigureRow(
                    key: const Key('budget-remaining'),
                    figures: [
                      Figure(label: vTexts.figToPay, value: money(vProvision.remainingCents)),
                      Figure(label: vTexts.figMonthsLeft, value: '${vProvision.monthsLeft}'),
                      Figure(
                        label: vTexts.figMonthly,
                        value: money(vProvision.remainingMonthlyCents),
                      ),
                    ],
                  ),
                for (var vIndex = 0; vIndex < 12; vIndex++)
                  if (vTotals[vIndex] > 0) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                      child: Text(
                        '${toBeginningOfSentenceCase(vMonth.format(DateTime(_year, vIndex + 1)))}'
                        ' - ${money(vTotals[vIndex])}',
                        key: Key('budget-month-${vIndex + 1}'),
                        style: Theme.of(pContext).textTheme.titleSmall,
                      ),
                    ),
                    for (final vExpense in vExpenses)
                      if (vExpense.date.month == vIndex + 1)
                        ListTile(
                          dense: true,
                          title: Text(
                            vExpense.installment
                                ? vTexts.yearBudgetInstallment
                                : vExpense.propertyTaxUnit == null
                                ? vExpense.name
                                : vTexts.yearBudgetPropertyTax(vExpense.propertyTaxUnit!),
                          ),
                          subtitle: Text(vDay.format(vExpense.date)),
                          trailing: Text(money(vExpense.cents)),
                        ),
                  ],
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Text(
                    vTexts.yearBudgetHint,
                    key: const Key('year-budget-hint'),
                    style: Theme.of(pContext).textTheme.bodySmall,
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
