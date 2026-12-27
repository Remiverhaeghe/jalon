import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/cash_flow.dart';
import '../logic/money.dart';
import 'figure_row.dart';
import 'theme.dart';

/// Les derniers mois en barres : entrées à gauche, sorties à droite de chaque mois ; un toucher sur
/// un mois donne ses chiffres (entrées, sorties, épargné et part épargnée).
class CashFlowBars extends StatefulWidget {
  const CashFlowBars({super.key, required this.months});

  final List<CashFlowMonth> months;

  @override
  State<CashFlowBars> createState() => _CashFlowBarsState();
}

class _CashFlowBarsState extends State<CashFlowBars> {
  int? _picked;

  static const _barHeight = 96.0;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vColors = JalonColors.of(pContext);
    final vLocale = Localizations.localeOf(pContext);
    String money(int pCents) => formatMoney(pCents, pLanguage: vLocale.languageCode);
    final vMonth = DateFormat.MMM(vLocale.toString());
    final vTop = widget.months.fold<int>(
      1,
      (pMax, pRow) =>
          [pMax, pRow.incomeCents, pRow.spentCents].reduce((pA, pB) => pA > pB ? pA : pB),
    );
    final vAt = _picked ?? widget.months.length - 1;
    final vRow = widget.months[vAt];
    double height(int pCents) => pCents <= 0 ? 2 : _barHeight * pCents / vTop;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: vTexts.cashFlowLabel(widget.months.length),
          child: SizedBox(
            height: _barHeight + 24,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (vIndex, vEntry) in widget.months.indexed)
                  Expanded(
                    child: InkWell(
                      key: Key('cash-flow-month-$vIndex'),
                      onTap: () => setState(() => _picked = vIndex),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 6,
                                height: height(vEntry.incomeCents),
                                color: vColors.upkeep,
                              ),
                              const SizedBox(width: 2),
                              Container(
                                width: 6,
                                height: height(vEntry.spentCents),
                                color: vColors.subscription,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            vMonth.format(vEntry.month),
                            style: Theme.of(pContext).textTheme.labelSmall?.copyWith(
                              fontWeight: vIndex == vAt ? FontWeight.bold : null,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        FigureRow(
          key: const Key('cash-flow-detail'),
          title: DateFormat.yMMMM(vLocale.toString()).format(vRow.month),
          figures: [
            Figure(label: vTexts.figIncome, value: money(vRow.incomeCents), color: vColors.upkeep),
            Figure(
              label: vTexts.figSpent,
              value: money(vRow.spentCents),
              color: vColors.subscription,
            ),
            Figure(label: vTexts.figSaved, value: money(vRow.savedCents)),
            if (vRow.savedPercent case final int vPercent)
              Figure(label: vTexts.figSavedRate, value: '$vPercent %'),
          ],
        ),
      ],
    );
  }
}
