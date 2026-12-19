import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/due.dart';
import '../logic/inventory.dart';
import '../logic/money.dart';
import '../state/items_controller.dart';
import '../state/settings_controller.dart';
import 'item_detail_screen.dart';
import 'borne_mark.dart';

/// Les appareils de la maison avec leur âge et leur prix d'achat ; ceux d'un certain âge sont
/// signalés pour y penser avant qu'ils ne lâchent.
class InventoryScreen extends StatelessWidget {
  const InventoryScreen({super.key, required this.items, this.settings});

  final ItemsController items;
  final SettingsController? settings;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLocale = Localizations.localeOf(pContext).toString();
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vMinYears = settings?.equipmentYears ?? 10;

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.inventoryTitle)),
      body: ListenableBuilder(
        listenable: items,
        builder: (pBuilder, _) {
          final vRows = inventory(items.items, items.now, pMinYears: vMinYears);
          final vTotal = inventoryTotalCents(vRows);

          return ListView(
            padding: const EdgeInsets.all(8),
            children: [
              if (vRows.isEmpty)
                EmptyNote(
                  text: vTexts.inventoryNone,
                  icon: Icons.inventory_2_outlined,
                  family: DueFamily.warranty,
                )
              else if (vTotal > 0)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    vTexts.inventoryTotal(formatMoney(vTotal, pLanguage: vLanguage)),
                    key: const Key('inventory-total'),
                    style: Theme.of(pContext).textTheme.titleMedium,
                  ),
                ),
              for (final vRow in vRows)
                ListTile(
                  key: Key('inventory-${vRow.item.id}'),
                  title: Text(vRow.item.name),
                  subtitle: Text(
                    [
                      vTexts.inventoryBought(
                        DateFormat.yMMMMd(vLocale).format(vRow.item.purchased!),
                        vRow.years,
                      ),
                      if (vRow.priceCents != null)
                        formatMoney(vRow.priceCents!, pLanguage: vLanguage),
                      if (vRow.old) vTexts.inventoryOld(vMinYears),
                    ].join('\n'),
                  ),
                  isThreeLine: vRow.old && vRow.priceCents != null,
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
