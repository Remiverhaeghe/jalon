import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/week_summary.dart';
import '../state/items_controller.dart';

/// Carte de l'accueil : ce qui tombe dans les sept prochains jours, avec le total des paiements et
/// la prochaine échéance. Absente quand la semaine est vide.
class WeekHomeCard extends StatelessWidget {
  const WeekHomeCard({super.key, required this.items});

  final ItemsController items;

  @override
  Widget build(BuildContext pContext) {
    final vSummary = weekSummary(items.events, items.now);
    final vFirst = vSummary.first;
    if (vFirst == null) {
      return const SizedBox.shrink();
    }
    final vTexts = AppLocalizations.of(pContext);
    final vLocale = Localizations.localeOf(pContext);
    final vDay = DateFormat.MMMEd(vLocale.toString()).format(vFirst.date);

    return Card(
      child: ListTile(
        key: const Key('home-week-card'),
        leading: const Icon(Icons.event_note_outlined),
        title: Text(vTexts.homeWeekTitle(vSummary.count)),
        subtitle: Text(
          [
            vTexts.homeWeekNext(vFirst.item.name, vDay),
            if (vSummary.paymentsCents > 0)
              vTexts.homeWeekPayments(
                formatMoney(vSummary.paymentsCents, pLanguage: vLocale.languageCode),
              ),
          ].join(' · '),
        ),
      ),
    );
  }
}
