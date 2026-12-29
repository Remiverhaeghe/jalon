import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../state/holdings_store.dart';
import '../logic/product_sheet.dart';
import '../state/product_sheets_store.dart';
import '../state/settings_controller.dart';
import 'section_title.dart';

/// Sur l'écran des comptes : les fiches de placement lues sur des brochures, avec la durée conseillée
/// et, quand la fiche est rattachée à un placement daté, où il en est. Rien ne s'affiche sans fiche.
class ProductSheetsSection extends StatelessWidget {
  const ProductSheetsSection({super.key, required this.settings, required this.now});

  final SettingsController settings;
  final DateTime now;

  static String _wrapperName(AppLocalizations pTexts, ProductWrapper pWrapper) =>
      switch (pWrapper) {
        ProductWrapper.lifeInsurance => pTexts.productSheetWrapperLife,
        ProductWrapper.securities => pTexts.productSheetWrapperSecurities,
        ProductWrapper.pea => pTexts.productSheetWrapperPea,
        ProductWrapper.retirement => pTexts.productSheetWrapperRetirement,
      };

  @override
  Widget build(BuildContext pContext) {
    final vSheets = settings.productSheets;
    if (vSheets.isEmpty) {
      return const SizedBox.shrink(key: Key('product-sheets-none'));
    }
    final vTexts = AppLocalizations.of(pContext);
    final vScheme = Theme.of(pContext).colorScheme;
    final vHoldings = settings.holdings;

    return Column(
      key: const Key('product-sheets'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle(pContext, Icons.menu_book_outlined, vTexts.productSheetsTitle),
        for (final vSheet in vSheets)
          Builder(
            builder: (pBuilder) {
              final vHolding = vHoldings.where((pOne) => pOne.id == vSheet.holdingId).firstOrNull;
              final vState = horizonState(vSheet, vHolding?.openedOn, now);
              final vLeft = horizonMonthsLeft(vSheet, vHolding?.openedOn, now);

              return Card(
                key: Key('product-sheet-${vSheet.id}'),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              vSheet.name,
                              style: Theme.of(pContext).textTheme.titleMedium,
                            ),
                          ),
                          PopupMenuButton<String?>(
                            key: Key('product-sheet-link-${vSheet.id}'),
                            tooltip: vTexts.productSheetLink,
                            icon: Icon(
                              vHolding == null ? Icons.link : Icons.link_off,
                              color: vHolding == null ? null : vScheme.primary,
                            ),
                            onSelected: (pId) =>
                                settings.linkProductSheet(vSheet.id, pId == '' ? null : pId),
                            itemBuilder: (pMenu) => [
                              if (vHolding != null)
                                PopupMenuItem<String?>(
                                  value: '',
                                  child: Text(vTexts.productSheetUnlink),
                                ),
                              for (final vOne in vHoldings)
                                PopupMenuItem<String?>(value: vOne.id, child: Text(vOne.name)),
                            ],
                          ),
                          IconButton(
                            key: Key('product-sheet-remove-${vSheet.id}'),
                            tooltip: vTexts.productSheetRemove,
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => settings.removeProductSheet(vSheet.id),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Chip(
                            key: Key('product-sheet-years-${vSheet.id}'),
                            avatar: const Icon(Icons.hourglass_bottom, size: 18),
                            label: Text(vTexts.productSheetYears(vSheet.horizonYears)),
                          ),
                          if (vSheet.capitalRisk)
                            Chip(
                              avatar: Icon(
                                Icons.warning_amber_rounded,
                                size: 18,
                                color: vScheme.error,
                              ),
                              label: Text(vTexts.productSheetCapital),
                            ),
                          if (vSheet.structured)
                            Chip(
                              avatar: const Icon(Icons.account_tree_outlined, size: 18),
                              label: Text(vTexts.productSheetStructured),
                            ),
                          for (final vWrapper in vSheet.wrappers)
                            Chip(label: Text(_wrapperName(vTexts, vWrapper))),
                        ],
                      ),
                      if (vState == HorizonState.reached || vState == HorizonState.soon)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Row(
                            key: Key('product-sheet-state-${vSheet.id}-${vState.name}'),
                            children: [
                              Icon(
                                vState == HorizonState.reached
                                    ? Icons.check_circle_outline
                                    : Icons.schedule,
                                size: 20,
                                color: vState == HorizonState.reached
                                    ? vScheme.primary
                                    : vScheme.tertiary,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                vState == HorizonState.reached
                                    ? vTexts.productSheetReached
                                    : vTexts.productSheetSoon(vLeft ?? 0),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        const SizedBox(height: 8),
      ],
    );
  }
}
