import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/home_cards.dart';
import '../state/settings_controller.dart';

/// Feuille « Organiser l'accueil » : l'ordre des cartes se change en les faisant glisser, et chacune
/// se masque d'un interrupteur.
Future<void> showHomeCardsSheet(BuildContext pContext, SettingsController pSettings) =>
    showModalBottomSheet<void>(
      context: pContext,
      isScrollControlled: true,
      builder: (pSheetContext) => ListenableBuilder(
        listenable: pSettings,
        builder: (pBuilder, _) {
          final vTexts = AppLocalizations.of(pSheetContext);
          final vOrder = pSettings.homeCards;
          final vHidden = pSettings.hiddenHomeCards;

          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    vTexts.homeCardsTitle,
                    style: Theme.of(pSheetContext).textTheme.titleMedium,
                  ),
                ),
                Flexible(
                  child: ReorderableListView(
                    shrinkWrap: true,
                    onReorderItem: (pOld, pNew) {
                      final vMoved = [...vOrder];
                      vMoved.insert(pNew, vMoved.removeAt(pOld));
                      pSettings.setHomeCards(vMoved, vHidden);
                    },
                    children: [
                      for (final vCard in vOrder)
                        SwitchListTile(
                          key: Key('home-card-${vCard.name}'),
                          title: Text(_label(vTexts, vCard)),
                          value: !vHidden.contains(vCard),
                          onChanged: (pOn) => pSettings.setHomeCards(
                            vOrder,
                            pOn ? ({...vHidden}..remove(vCard)) : {...vHidden, vCard},
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

String _label(AppLocalizations pTexts, HomeCard pCard) => switch (pCard) {
  HomeCard.tax => pTexts.homeCardTax,
  HomeCard.week => pTexts.homeCardWeek,
  HomeCard.rental => pTexts.homeRentalTitle,
  HomeCard.budget => pTexts.homeBudgetTitle,
};
