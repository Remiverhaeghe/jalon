import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/cost_ranking.dart';
import '../logic/money.dart';
import '../state/items_controller.dart';
import 'item_detail_screen.dart';

/// Ce que coûte chaque contrat, du plus cher au moins cher, avec le total par an.
class CostsScreen extends StatelessWidget {
  const CostsScreen({super.key, required this.items});

  final ItemsController items;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.costsTitle)),
      body: ListenableBuilder(
        listenable: items,
        builder: (pBuilder, _) {
          final vRows = costRanking(items.items, items.now);
          final vTotal = vRows.fold<int>(0, (pSum, pRow) => pSum + pRow.yearlyCents);

          return ListView(
            padding: const EdgeInsets.all(8),
            children: [
              if (vRows.isEmpty)
                Padding(padding: const EdgeInsets.all(8), child: Text(vTexts.costsNone))
              else
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    vTexts.costsTotal(formatMoney(vTotal, pLanguage: vLanguage)),
                    key: const Key('costs-total'),
                    style: Theme.of(pContext).textTheme.titleMedium,
                  ),
                ),
              for (final vRow in vRows)
                ListTile(
                  key: Key('cost-${vRow.item.id}'),
                  title: Text(vRow.item.name),
                  subtitle: Text(
                    vTexts.costsRow(
                      formatMoney(vRow.yearlyCents, pLanguage: vLanguage),
                      formatMoney(vRow.monthlyCents, pLanguage: vLanguage),
                    ),
                  ),
                  onTap: () => Navigator.of(pContext).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ItemDetailScreen(items: items, id: vRow.item.id),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
