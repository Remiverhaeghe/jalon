import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/incomplete.dart';
import '../state/items_controller.dart';
import 'item_detail_screen.dart';

String _missingLabel(AppLocalizations pTexts, MissingField pField) => switch (pField) {
  MissingField.amount => pTexts.missingAmount,
  MissingField.period => pTexts.missingPeriod,
  MissingField.notice => pTexts.missingNotice,
  MissingField.rhythm => pTexts.missingRhythm,
  MissingField.purchased => pTexts.missingPurchased,
  MissingField.warrantyMonths => pTexts.missingWarranty,
};

/// Les éléments auxquels il manque une donnée, avec ce qui manque, pour les compléter d'un geste.
class IncompleteScreen extends StatelessWidget {
  const IncompleteScreen({super.key, required this.items});

  final ItemsController items;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.incompleteTitle)),
      body: ListenableBuilder(
        listenable: items,
        builder: (pBuilder, _) {
          final vFound = incompleteItems(items.items);

          return ListView(
            padding: const EdgeInsets.all(8),
            children: [
              if (vFound.isEmpty)
                Padding(padding: const EdgeInsets.all(8), child: Text(vTexts.incompleteNone)),
              for (final vOne in vFound)
                ListTile(
                  key: Key('incomplete-${vOne.item.id}'),
                  title: Text(vOne.item.name),
                  subtitle: Text(
                    vTexts.incompleteRow(
                      vOne.missing.map((pField) => _missingLabel(vTexts, pField)).join(', '),
                    ),
                  ),
                  onTap: () => Navigator.of(pContext).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ItemDetailScreen(items: items, id: vOne.item.id),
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
