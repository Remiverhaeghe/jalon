import '../logic/quotes.dart';
import '../net/quote_link.dart';
import 'holding_costs_store.dart';
import 'holdings_store.dart';
import 'net_worth_now.dart';
import 'settings_controller.dart';

/// Les cours en ligne sont éteints au départ ; l'utilisateur les allume.
extension QuotesSettings on SettingsController {
  bool get quotesEnabled => rawSetting('quotesEnabled') == true;

  Future<void> setQuotesEnabled(bool pOn) => setRawSetting('quotesEnabled', pOn);
}

/// Ce que la mise à jour a fait : placements mis à jour, laissés (cours dans une autre devise) ou
/// en échec.
class QuoteRun {
  const QuoteRun({this.updated = 0, this.skipped = 0, this.failed = 0});

  final int updated;
  final int skipped;
  final int failed;
}

/// Met à jour la valeur de chaque placement qui a un code de titre et un nombre de parts, d'après
/// le dernier cours en euros. Sans l'accord de l'utilisateur, ne contacte rien.
Future<QuoteRun> refreshQuotes(SettingsController pSettings, QuoteLink pLink, DateTime pNow) async {
  if (!pSettings.quotesEnabled) {
    return const QuoteRun();
  }
  var vUpdated = 0;
  var vSkipped = 0;
  var vFailed = 0;
  for (final vCosts in pSettings.holdingCosts) {
    if (vCosts.ticker.isEmpty || vCosts.sharesMilli <= 0) {
      continue;
    }
    final vHolding = pSettings.holdings.where((pOne) => pOne.id == vCosts.holdingId).firstOrNull;
    if (vHolding == null) {
      continue;
    }
    final vQuote = await pLink.fetch(vCosts.ticker);
    if (vQuote == null) {
      vFailed++;
    } else if (vQuote.currency != 'EUR') {
      vSkipped++;
    } else {
      await pSettings.setHolding(
        vHolding.withCents(quotedValueCents(vCosts.sharesMilli, vQuote.priceCents), pNow),
      );
      vUpdated++;
    }
  }

  if (vUpdated > 0) {
    await pSettings.recordNetWorthNow(
      pNow,
      netWorthNow(pSettings, pNow).netCents,
      pPlaces: placeCentsNow(pSettings),
    );
  }

  return QuoteRun(updated: vUpdated, skipped: vSkipped, failed: vFailed);
}
