import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/profit_share.dart';
import 'stat_tile.dart';

/// « Mon intéressement » : le total de l'année et de l'année d'avant lus sur les bulletins, et ce
/// qui reste perçu ou placé. Un montant à saisir pour simuler la prochaine prime.
class ProfitShareScreen extends StatefulWidget {
  const ProfitShareScreen({
    super.key,
    required this.thisYearCents,
    required this.lastYearCents,
    this.taxPermille,
  });

  final int thisYearCents;
  final int lastYearCents;
  final int? taxPermille;

  @override
  State<ProfitShareScreen> createState() => _ProfitShareScreenState();
}

class _ProfitShareScreenState extends State<ProfitShareScreen> {
  late final _amount = TextEditingController(
    text: widget.thisYearCents > 0
        ? _format(widget.thisYearCents)
        : (widget.lastYearCents > 0 ? _format(widget.lastYearCents) : ''),
  );

  static String _format(int pCents) => (pCents / 100).toStringAsFixed(2).replaceAll('.', ',');

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
    final vNet = profitShareNet(
      parseCents(_amount.text) ?? 0,
      pTaxPermille: widget.taxPermille ?? 0,
    );

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.profitTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              if (widget.thisYearCents > 0)
                SizedBox(
                  width: 170,
                  child: StatTile(
                    key: const Key('profit-this'),
                    icon: Icons.savings_outlined,
                    color: Colors.teal,
                    value: money(widget.thisYearCents),
                    caption: vTexts.profitThisYear,
                  ),
                ),
              if (widget.lastYearCents > 0)
                SizedBox(
                  width: 170,
                  child: StatTile(
                    key: const Key('profit-last'),
                    icon: Icons.history,
                    color: Colors.blueGrey,
                    value: money(widget.lastYearCents),
                    caption: vTexts.profitLastYear,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('profit-amount'),
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.edit_outlined),
              labelText: vTexts.profitAmount,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          if (vNet != null)
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: 170,
                  child: StatTile(
                    key: const Key('profit-cashed'),
                    icon: Icons.account_balance_wallet_outlined,
                    color: Colors.amber,
                    value: money(vNet.cashedCents),
                    caption: vTexts.profitCashed,
                  ),
                ),
                SizedBox(
                  width: 170,
                  child: StatTile(
                    key: const Key('profit-placed'),
                    icon: Icons.trending_up,
                    color: Colors.green,
                    value: money(vNet.placedCents),
                    caption: vTexts.profitPlaced,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
