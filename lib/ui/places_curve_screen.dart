import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/net_worth.dart';
import '../state/holdings_store.dart';
import '../state/settings_controller.dart';
import 'holdings_screen.dart' show placeLabel;

/// L'évolution de chaque lieu (banque, assurance vie, bourse, épargne salariale) mois après mois :
/// une ligne par lieu, ses barres sur les douze derniers mois et sa valeur du dernier mois relevé.
class PlacesCurveScreen extends StatelessWidget {
  const PlacesCurveScreen({super.key, required this.settings});

  final SettingsController settings;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLocale = Localizations.localeOf(pContext);
    final vMonth = DateFormat.MMM(vLocale.toString());
    final vAll = settings.netWorthHistory.where((pOne) => pOne.places.isNotEmpty).toList();
    final vPoints = vAll.length > 12 ? vAll.sublist(vAll.length - 12) : vAll;

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.placesCurveTitle)),
      body: ListView(
        children: [
          for (final vPlace in HoldingPlace.values)
            if (vPoints.any((pOne) => (pOne.places[vPlace.name] ?? 0) > 0))
              _row(pContext, vTexts, vPlace, vPoints, vMonth, vLocale.languageCode),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext pContext,
    AppLocalizations pTexts,
    HoldingPlace pPlace,
    List<NetWorthPoint> pPoints,
    DateFormat pMonth,
    String pLanguage,
  ) {
    final vValues = [for (final vOne in pPoints) vOne.places[pPlace.name] ?? 0];
    final vHigh = vValues.reduce((pA, pB) => pA > pB ? pA : pB);
    final vColor = Theme.of(pContext).colorScheme.primary;

    return Padding(
      key: Key('places-curve-${pPlace.name}'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(placeLabel(pTexts, pPlace))),
              Text(
                formatMoney(vValues.last, pLanguage: pLanguage),
                style: Theme.of(pContext).textTheme.titleMedium,
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 64,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var vIndex = 0; vIndex < pPoints.length; vIndex++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Tooltip(
                        message: pMonth.format(pPoints[vIndex].month),
                        child: Container(height: 4 + 56 * vValues[vIndex] / vHigh, color: vColor),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
