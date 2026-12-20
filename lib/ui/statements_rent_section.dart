import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/rent_matching.dart';
import '../logic/statement.dart';
import '../state/settings_controller.dart';

/// Sous le relevé : les loyers retrouvés (entrée du montant du loyer sur un mois de bail) et un
/// bouton pour les noter reçus. Absente sans bail ou sans loyer retrouvé.
class StatementsRentSection extends StatelessWidget {
  const StatementsRentSection({super.key, required this.lines, required this.settings});

  final List<StatementLine> lines;
  final SettingsController settings;

  @override
  Widget build(BuildContext pContext) {
    final vData = settings.rental;
    final vMatches = matchRentPayments(lines, vData);
    if (vMatches.isEmpty) {
      return const SizedBox.shrink();
    }
    final vTexts = AppLocalizations.of(pContext);
    final vLocale = Localizations.localeOf(pContext);
    final vMonth = DateFormat.yMMMM(vLocale.toString());
    String unitName(String pUnitId) =>
        [
          for (final vUnit in vData.units)
            if (vUnit.id == pUnitId) vUnit.name,
        ].firstOrNull ??
        '';

    return Card(
      key: const Key('statements-rent'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              vTexts.statementsRentFound(vMatches.length),
              style: Theme.of(pContext).textTheme.titleMedium,
            ),
            for (final vMatch in vMatches)
              Text(
                vTexts.statementsRentLine(
                  unitName(vMatch.lease.unitId),
                  vMonth.format(vMatch.month),
                  formatMoney(vMatch.line.cents, pLanguage: vLocale.languageCode),
                ),
              ),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                key: const Key('statements-rent-apply'),
                onPressed: () async {
                  var vNext = settings.rental;
                  for (final vMatch in vMatches) {
                    vNext = vNext.withPayment(vMatch.payment);
                  }
                  await settings.setRental(vNext);
                },
                child: Text(vTexts.statementsRentApply),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
